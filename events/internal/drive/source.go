package drive

import (
	"cmp"
	"context"
	"encoding/base64"
	"encoding/json"
	"errors"
	"fmt"
	"net/http"
	"slices"
	"strconv"
	"strings"

	"github.com/rokrokss/recly/events/internal/library"
)

// Source reads Recly recordings in Drive for the read tools — list_recordings, get_transcript and
// get_summary — through Google's Drive MCP server (MCP), as Google's terms ask of an agent's access
// (docs/recly.md §15 §9). A recording's transcript, summary and the user's notes are downloaded only
// when the agent calls one of them; nothing is cached.
//
// Every call counts against one daily quota that all users of Recly's Google client share, so the
// tools read what search results already carry: a recording's folder gives its base name, and its
// description the title (docs/recly.md §3 "Titles"). The meta is not downloaded, so the Drive server
// gives a recording's base name as its recordingId, and no duration.
type Source struct {
	MCP *MCP
}

// mcpFile is a Drive MCP search hit: the fields the tools read.
type mcpFile struct {
	ID          string `json:"id"`
	Title       string `json:"title"`
	MimeType    string `json:"mimeType"`
	ParentID    string `json:"parentId"`
	Description string `json:"description"`
	FileSize    string `json:"fileSize"`
	CreatedTime string `json:"createdTime"`
}

const (
	folderMime = "application/vnd.google-apps.folder"
	// recordingFolders finds the recording folders. Drive MCP's `title contains` matches the start of
	// a word, and a base name's underscores split it into words (`title contains '01M6QQ4S'` and
	// `'202611'` found `20261106T060112Z_desktop_01M6QQ4S`, 2026-12-01), so its source word finds every
	// base name (docs/recly.md §3 "Naming rules"); ParseBase picks them out from the user's own
	// folders that have the word too.
	recordingFolders = "mimeType = '" + folderMime + "' and (title contains 'watch' or title contains 'phone' or " +
		"title contains 'desktop' or title contains 'import')"
	// mcpPageSize is the largest page Drive MCP serves: with 1000, the second page failed (2026-12-01).
	mcpPageSize = 100
	// mcpPages bounds one search: 5,000 recordings.
	mcpPages = 50
	// titleChunk is how many titles one search joins with `or`: 20 is what was tried on the real
	// server (2026-12-01), and a refused query still counts against the quota.
	titleChunk = 20
)

// errOther says a base name holds a different recording than the one asked for.
var errOther = errors.New("another recording")

// search returns every hit of a Drive MCP query. A page can come back short, even empty, with a
// next page token (2026-12-01), so the token is followed to the end; a hit repeated across pages
// is kept once.
func (s *Source) search(ctx context.Context, query string) ([]mcpFile, error) {
	var out []mcpFile
	seen := map[string]bool{}
	token := ""
	for range mcpPages {
		args := map[string]any{"query": query, "pageSize": mcpPageSize, "excludeContentSnippets": true}
		if token != "" {
			args["pageToken"] = token
		}
		var page struct {
			Files         []mcpFile `json:"files"`
			NextPageToken string    `json:"nextPageToken"`
		}
		if err := s.MCP.Call(ctx, "search_files", args, &page); err != nil {
			return nil, err
		}
		for _, f := range page.Files {
			if !seen[f.ID] {
				seen[f.ID] = true
				out = append(out, f)
			}
		}
		if page.NextPageToken == "" {
			return out, nil
		}
		token = page.NextPageToken
	}
	return nil, fmt.Errorf("drive mcp: a search ran past %d results", mcpPages*mcpPageSize)
}

// byTitle returns the files and folders with any of the titles.
func (s *Source) byTitle(ctx context.Context, titles []string) ([]mcpFile, error) {
	var out []mcpFile
	for start := 0; start < len(titles); start += titleChunk {
		var terms []string
		for _, t := range titles[start:min(start+titleChunk, len(titles))] {
			terms = append(terms, "title = "+quote(t))
		}
		files, err := s.search(ctx, strings.Join(terms, " or "))
		if err != nil {
			return nil, err
		}
		out = append(out, files...)
	}
	return out, nil
}

// download returns a file's content, refusing one longer than limit before it is fetched.
func (s *Source) download(ctx context.Context, f mcpFile, limit int64) ([]byte, error) {
	if n, err := strconv.ParseInt(f.FileSize, 10, 64); err == nil && n > limit {
		return nil, fmt.Errorf("%w: more than %d bytes", library.ErrTooLarge, limit)
	}
	var d struct {
		Content string `json:"content"`
	}
	if err := s.MCP.Call(ctx, "download_file_content", map[string]any{"fileId": f.ID}, &d); err != nil {
		return nil, err
	}
	b, err := base64.StdEncoding.DecodeString(d.Content)
	if err != nil {
		return nil, fmt.Errorf("drive mcp: download of %s: %w", f.ID, err)
	}
	if int64(len(b)) > limit {
		return nil, fmt.Errorf("%w: more than %d bytes", library.ErrTooLarge, limit)
	}
	return b, nil
}

// Recordings lists recordings by their folders, newest first: a base name starts with the start
// time, so name order is start order. Drive MCP cannot sort by name, so every recording folder is
// read and sorted here. A folder whose `{base}.meta.json` is not there is an upload still going
// (docs/recly.md §3), and is not listed yet, so a page can hold fewer than limit.
func (s *Source) Recordings(ctx context.Context, limit int, cursor string, span library.Span) ([]library.Recording, string, error) {
	after, ok := parseListCursor(cursor)
	if !ok {
		return nil, "", &library.ToolError{Message: "cursor is not one list_recordings returned"}
	}
	folders, err := s.search(ctx, recordingFolders)
	if err != nil {
		return nil, "", explain(err)
	}
	type item struct {
		base   library.Base
		folder mcpFile
	}
	var candidates []item
	for _, f := range folders {
		b, ok := library.ParseBase(f.Title)
		if !ok || f.MimeType != folderMime || after != "" && b.Name >= after || !span.Contains(b.StartedAt) {
			continue
		}
		candidates = append(candidates, item{base: b, folder: f})
	}
	slices.SortFunc(candidates, func(x, y item) int {
		return cmp.Or(strings.Compare(y.base.Name, x.base.Name), strings.Compare(x.folder.ID, y.folder.ID))
	})
	next := ""
	if len(candidates) > limit {
		candidates = candidates[:limit]
		next = listCursor{After: candidates[limit-1].base.Name}.String()
	}
	var titles []string
	for _, it := range candidates {
		titles = append(titles, library.MetaName(it.base.Name), library.TranscriptTxtName(it.base.Name))
	}
	files, err := s.byTitle(ctx, titles)
	if err != nil {
		return nil, "", explain(err)
	}
	has := map[[2]string]bool{} // {folder ID, file title}
	for _, f := range files {
		has[[2]string{f.ParentID, f.Title}] = true
	}
	out := []library.Recording{}
	seen := map[string]bool{}
	for _, it := range candidates {
		if !has[[2]string{it.folder.ID, library.MetaName(it.base.Name)}] || seen[it.base.Name] {
			continue
		}
		seen[it.base.Name] = true
		out = append(out, library.Recording{
			RecordingID: it.base.Name, Title: library.TitleOf(it.folder.Description), StartedAt: library.StartedAtOf(it.base),
			Source: it.base.Source, HasTranscript: has[[2]string{it.folder.ID, library.TranscriptTxtName(it.base.Name)}],
		})
	}
	return out, next, nil
}

// listCursor is where the next list_recordings page starts: after the base name of the last
// recording the call before looked at.
type listCursor struct {
	After string `json:"a"`
}

func (c listCursor) String() string {
	b, _ := json.Marshal(c)
	return base64.RawURLEncoding.EncodeToString(b)
}

func parseListCursor(s string) (string, bool) {
	if s == "" {
		return "", true
	}
	var c listCursor
	b, err := base64.RawURLEncoding.DecodeString(s)
	if err != nil || json.Unmarshal(b, &c) != nil {
		return "", false
	}
	if _, ok := library.ParseBase(c.After); !ok {
		return "", false
	}
	return c.After, true
}

// Transcript finds a recording (find) and reads its transcript: the JSON if it parses, else the .txt.
func (s *Source) Transcript(ctx context.Context, id string) (*library.Transcript, error) {
	var t *library.Transcript
	err := s.find(ctx, id, func(r *recording) error {
		if f, ok := r.files[library.TranscriptJSONName(r.base.Name)]; ok {
			body, err := s.download(ctx, f, library.MaxTranscriptBytes)
			if err != nil {
				return err
			}
			t, _ = library.FromJSON(body) // a JSON that does not parse falls back to the .txt
		}
		if f, ok := r.files[library.TranscriptTxtName(r.base.Name)]; ok && t == nil {
			body, err := s.download(ctx, f, library.MaxTranscriptBytes)
			if err != nil {
				return err
			}
			t = library.FromText(body)
		}
		if t == nil {
			return library.ErrNoTranscript
		}
		if r.want != "" && library.IsRecordingID(t.RecordingID) && t.RecordingID != r.want {
			t = nil
			return errOther
		}
		t.RecordingID, t.Title, t.StartedAt = r.base.Name, r.title, library.StartedAtOf(r.base)
		return nil
	})
	return t, err
}

// Summary finds a recording (find) and reads its summary and the user's notes, and the speakers of
// its JSON transcript when a to-do names its owner.
func (s *Source) Summary(ctx context.Context, id string) (*library.SummaryFiles, error) {
	var out *library.SummaryFiles
	err := s.find(ctx, id, func(r *recording) error {
		out = &library.SummaryFiles{RecordingID: r.base.Name, Title: r.title, StartedAt: library.StartedAtOf(r.base)}
		for _, file := range []struct {
			name string
			into *[]byte
		}{{library.NotesName(r.base.Name), &out.Notes}, {library.MemoName(r.base.Name), &out.Memo}} {
			if f, ok := r.files[file.name]; ok {
				b, err := s.download(ctx, f, library.MaxNotesBytes)
				if err != nil {
					return err
				}
				*file.into = b
			}
		}
		// Asked for by recordingId: the summary and the notes say whose folder this is, as the
		// transcript does for Transcript, so that a recording that shares the ID prefix does not
		// answer for this one.
		if r.want != "" {
			for _, b := range [][]byte{out.Notes, out.Memo} {
				var d struct {
					RecordingID string `json:"recordingId"`
				}
				if json.Unmarshal(b, &d) == nil && library.IsRecordingID(d.RecordingID) && d.RecordingID != r.want {
					out = nil
					return errOther
				}
			}
		}
		if f, ok := r.files[library.TranscriptJSONName(r.base.Name)]; ok && library.NeedsSpeakers(out.Notes) {
			b, err := s.download(ctx, f, library.MaxTranscriptBytes)
			if err != nil {
				return err
			}
			out.Speakers = library.SpeakersOf(b)
		}
		return nil
	})
	return out, err
}

// recording is a recording's folder in Drive and the files of it the read tools use.
type recording struct {
	base  library.Base
	files map[string]mcpFile
	title *string
	// want is the recordingId asked for, "" when it was asked for by base name.
	want string
}

// find calls read with the recording named by id: its base name, or its recordingId through the
// recording folders whose base name ends with its first eight characters, newest first. When more
// than one does — recordings started within a fraction of a second of each other — each one's meta
// says whose it is; read also answers errOther for a folder that holds another recording, and the
// search goes on.
func (s *Source) find(ctx context.Context, id string, read func(*recording) error) error {
	if b, ok := library.ParseBase(id); ok {
		r, err := s.open(ctx, b, "")
		if err == nil {
			err = read(r)
		}
		return explain(err)
	}
	if !library.IsRecordingID(id) {
		return library.ErrNotFound
	}
	folders, err := s.search(ctx, "mimeType = '"+folderMime+"' and title contains "+quote(id[:8]))
	if err != nil {
		return explain(err)
	}
	var bases []library.Base
	for _, f := range folders {
		if b, ok := library.ParseBase(f.Title); ok && b.Prefix == id[:8] && !slices.Contains(bases, b) {
			bases = append(bases, b)
		}
	}
	slices.SortFunc(bases, func(x, y library.Base) int { return strings.Compare(y.Name, x.Name) })
	for _, b := range bases {
		r, err := s.open(ctx, b, id)
		if err == nil && len(bases) > 1 {
			err = s.checkMeta(ctx, r)
		}
		if err == nil {
			err = read(r)
		}
		if errors.Is(err, errOther) {
			continue
		}
		return explain(err)
	}
	return library.ErrNotFound
}

// open finds the folder of the recording with base name b and the files in it, with one search;
// want, when set, is the recordingId asked for.
func (s *Source) open(ctx context.Context, b library.Base, want string) (*recording, error) {
	jsonName, txtName := library.TranscriptJSONName(b.Name), library.TranscriptTxtName(b.Name)
	hits, err := s.byTitle(ctx, []string{b.Name, library.MetaName(b.Name), jsonName, txtName,
		library.NotesName(b.Name), library.MemoName(b.Name)})
	if err != nil {
		return nil, err
	}
	// Newest first: a recording run again to another folder has two, and the newest transcript's
	// folder is the one.
	slices.SortStableFunc(hits, func(x, y mcpFile) int { return strings.Compare(y.CreatedTime, x.CreatedTime) })
	folderID := ""
	for _, f := range hits {
		if f.ParentID != "" && (f.Title == jsonName || f.Title == txtName) {
			folderID = f.ParentID
			break
		}
	}
	if folderID == "" {
		for _, f := range hits {
			if f.ParentID != "" && f.MimeType != folderMime {
				folderID = f.ParentID
				break
			}
		}
	}
	if folderID == "" {
		return nil, library.ErrNotFound
	}
	r := &recording{base: b, files: map[string]mcpFile{}, want: want}
	for _, f := range hits {
		switch {
		case f.ID == folderID:
			// The folder's description is the canonical title on Drive (docs/recly.md §3 "Titles").
			r.title = library.TitleOf(f.Description)
		case f.ParentID == folderID && f.MimeType != folderMime:
			if _, dup := r.files[f.Title]; !dup {
				r.files[f.Title] = f
			}
		}
	}
	return r, nil
}

// checkMeta answers errOther when r's meta names another recording than the one asked for.
func (s *Source) checkMeta(ctx context.Context, r *recording) error {
	f, ok := r.files[library.MetaName(r.base.Name)]
	if !ok {
		return nil
	}
	b, err := s.download(ctx, f, library.MaxMetaBytes)
	if err != nil {
		return err
	}
	if m, _ := library.ParseMeta(b); m != nil && library.IsRecordingID(m.RecordingID) && m.RecordingID != r.want {
		return errOther
	}
	return nil
}

// explain adds what to do to a Drive refusal the user can fix.
func explain(err error) error {
	var se *StatusError
	if !errors.As(err, &se) {
		return err
	}
	switch {
	case se.Status == http.StatusTooManyRequests:
		return fmt.Errorf("%w — Google's daily limit on reading Drive for agents is used up for now; try again tomorrow. "+
			"With a Google client of your own, the limit is your project's: run `recly-events init --google-client FILE --google-agent-client FILE`", err)
	case se.Status == http.StatusUnauthorized || se.Status == http.StatusForbidden:
		return fmt.Errorf("%w — Google did not allow reading Drive for the agent; run `recly-events init` again with the same Google options, "+
			"and with a Google client of your own allow it to see your Drive files", err)
	}
	return err
}

// CheckMCP makes one Drive MCP call, init's check that the agent's sign-in works. It counts
// against the quota like any other.
func CheckMCP(ctx context.Context, m *MCP) error {
	var page struct {
		Files []json.RawMessage `json:"files"`
	}
	args := map[string]any{"query": "title = 'recly-events check'", "pageSize": 1, "excludeContentSnippets": true}
	return explain(m.Call(ctx, "search_files", args, &page))
}
