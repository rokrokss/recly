// Package state keeps everything recly-events must remember across restarts in one JSON file:
// the Drive change cursor, the event subscriptions, the event inbox, the delivery queue and when the
// agent last called the inbox tools.
// One owner, tens of rows: a file written atomically is enough, and it can be read by
// `recly-events status` while `serve` runs.
package state

import (
	"encoding/json"
	"errors"
	"fmt"
	"io/fs"
	"os"
	"path/filepath"
	"sync"
	"time"
)

// State is the whole persisted document.
type State struct {
	Drive         Drive                    `json:"drive"`
	Subscriptions map[string]*Subscription `json:"subscriptions"`
	Inbox         []*InboxEvent            `json:"inbox"`
	Outbox        []*OutboxItem            `json:"outbox"`
	LastDelivery  *DeliveryResult          `json:"lastDelivery,omitempty"`
	// SubscriptionEndedAt is when the last subscription went — unsubscribed, or refused with 410 —
	// until a new one arrives, so the user can be told to ask the agent again.
	SubscriptionEndedAt *time.Time `json:"subscriptionEndedAt,omitempty"`
	// AgentCalls is when the agent last called get_pending_events, get_transcript and
	// acknowledge_events, by tool name; a tool not in it was never called.
	AgentCalls map[string]time.Time `json:"agentCalls,omitempty"`
}

// SubscriptionsEnded says there were subscriptions and none is left: the agent unsubscribed, or
// a callback answered 410. Subscriptions never expire here, so nothing else ends one.
func (s *State) SubscriptionsEnded() bool {
	return len(s.Subscriptions) == 0 && s.SubscriptionEndedAt != nil
}

// Drive is the change-feed position and what has already been announced.
type Drive struct {
	// PageToken is the Drive changes cursor. Empty until the first poll, which records the
	// current position without announcing older transcripts.
	PageToken     string    `json:"pageToken,omitempty"`
	LastPollAt    time.Time `json:"lastPollAt,omitzero"`
	LastSuccessAt time.Time `json:"lastSuccessAt,omitzero"`
	LastError     string    `json:"lastError,omitempty"`
	// Seen maps a transcript file ID to the content version already announced, so a change
	// that touches only metadata does not announce the same transcript twice.
	Seen map[string]string `json:"seen"`
	// SeenAt is when each Seen entry was written. Prune drops an entry after SeenKeep.
	SeenAt map[string]time.Time `json:"seenAt,omitempty"`
}

// SeenKeep is how long a Seen entry is kept: Google's Workspace AI Tools terms let what Google
// tells about a file be kept 30 days at most (https://workspace.google.com/terms/ai-tools, last
// modified 2026-11-24, read 2026-12-01; docs/recly.md §15 §9).
const SeenKeep = 30 * 24 * time.Hour

// Note records that version of the transcript file id was seen at now.
func (d *Drive) Note(id, version string, now time.Time) {
	d.Seen[id] = version
	d.SeenAt[id] = now
}

// Prune drops the Seen entries older than SeenKeep. An entry without a time, written before
// times were kept, starts its 30 days now.
func (d *Drive) Prune(now time.Time) {
	for id := range d.Seen {
		at, ok := d.SeenAt[id]
		switch {
		case !ok:
			d.SeenAt[id] = now
		case now.Sub(at) > SeenKeep:
			delete(d.Seen, id)
			delete(d.SeenAt, id)
		}
	}
	for id := range d.SeenAt {
		if _, ok := d.Seen[id]; !ok {
			delete(d.SeenAt, id)
		}
	}
}

// Subscription is one events/subscribe from ChatGPT.
type Subscription struct {
	ID             string    `json:"id"`
	URL            string    `json:"url"`
	Secret         string    `json:"secret"`
	PreviousSecret string    `json:"previousSecret,omitempty"`
	RotationUntil  time.Time `json:"rotationUntil,omitzero"`
	CreatedAt      time.Time `json:"createdAt"`
	RefreshedAt    time.Time `json:"refreshedAt"`
}

// InboxEvent is an event as the agent reads it back with get_pending_events.
type InboxEvent struct {
	EventID   string          `json:"eventId"`
	Name      string          `json:"name"`
	Timestamp time.Time       `json:"timestamp"`
	Data      json.RawMessage `json:"data"`
	AckedAt   *time.Time      `json:"ackedAt,omitempty"`
}

// OutboxItem is one event still to be delivered to one subscription.
type OutboxItem struct {
	EventID        string    `json:"eventId"`
	SubscriptionID string    `json:"subscriptionId"`
	Attempts       int       `json:"attempts"`
	FirstAt        time.Time `json:"firstAt"`
	NextAt         time.Time `json:"nextAt"`
}

// DeliveryResult is the outcome of the most recent delivery attempt, for status.
type DeliveryResult struct {
	At             time.Time `json:"at"`
	EventID        string    `json:"eventId"`
	SubscriptionID string    `json:"subscriptionId"`
	Status         int       `json:"status"`
	Error          string    `json:"error,omitempty"`
}

// Store guards the State and writes it to disk after every change.
type Store struct {
	path string
	mu   sync.Mutex
	st   *State
}

// Open loads the state file, or starts empty when it does not exist yet.
func Open(path string) (*Store, error) {
	st, err := Read(path)
	if err != nil {
		return nil, err
	}
	return &Store{path: path, st: st}, nil
}

// Read loads a state file without taking ownership of it (for status).
func Read(path string) (*State, error) {
	st := &State{}
	b, err := os.ReadFile(path)
	switch {
	case errors.Is(err, fs.ErrNotExist):
	case err != nil:
		return nil, err
	default:
		if err := json.Unmarshal(b, st); err != nil {
			return nil, fmt.Errorf("read %s: %w", path, err)
		}
	}
	if st.Subscriptions == nil {
		st.Subscriptions = map[string]*Subscription{}
	}
	if st.Drive.Seen == nil {
		st.Drive.Seen = map[string]string{}
	}
	if st.Drive.SeenAt == nil {
		st.Drive.SeenAt = map[string]time.Time{}
	}
	return st, nil
}

// View runs fn with the state locked. fn must not keep references past its return.
func (s *Store) View(fn func(*State)) {
	s.mu.Lock()
	defer s.mu.Unlock()
	fn(s.st)
}

// Update runs fn with the state locked and saves the result when fn returns nil.
// Never call the network from fn: the lock would be held across it.
func (s *Store) Update(fn func(*State) error) error {
	s.mu.Lock()
	defer s.mu.Unlock()
	if err := fn(s.st); err != nil {
		return err
	}
	return s.save()
}

func (s *Store) save() error {
	b, err := json.MarshalIndent(s.st, "", "  ")
	if err != nil {
		return err
	}
	if err := os.MkdirAll(filepath.Dir(s.path), 0o700); err != nil {
		return err
	}
	tmp := s.path + ".tmp"
	if err := os.WriteFile(tmp, b, 0o600); err != nil {
		return err
	}
	return os.Rename(tmp, s.path)
}
