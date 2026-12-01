package drive

import (
	"bufio"
	"bytes"
	"context"
	"encoding/json"
	"fmt"
	"io"
	"net/http"
	"strings"
	"sync/atomic"

	"github.com/rokrokss/recly/events/internal/library"
)

// MCPEndpoint is Google's Drive MCP server for a client that cannot show the user a form: a tool
// that would need the user's approval fails instead of asking (docs/recly.md §15 §9). Google's
// Workspace AI Tools terms require an AI agent's access to go through Google's MCP servers
// (https://workspace.google.com/terms/ai-tools, last modified 2026-11-24, read 2026-12-01), so the
// read tools call it with a client marked "for an AI-powered agent"; the watcher stays on the
// Drive API.
const MCPEndpoint = "https://drivemcp.googleapis.com/mcp/v1self"

// MCP calls Drive MCP tools over streamable HTTP. The server keeps no session: a tools/call needs
// no initialize before it (checked 2026-12-01), so each call is one request. Each counts against the
// Google Cloud project's daily Drive MCP quota, failed ones too, so nothing is retried.
type MCP struct {
	Client *http.Client
	// URL defaults to MCPEndpoint. Tests point it at a fake.
	URL string

	nextID atomic.Int64
}

// ToolFailure is a Drive MCP tool's own error: the call reached the tool, which refused it.
type ToolFailure struct{ Text string }

func (e *ToolFailure) Error() string { return "drive mcp: " + e.Text }

// RPCError is a JSON-RPC error from the Drive MCP server.
type RPCError struct {
	Code    int    `json:"code"`
	Message string `json:"message"`
}

func (e *RPCError) Error() string { return fmt.Sprintf("drive mcp: error %d: %s", e.Code, e.Message) }

// maxMCPBytes bounds one answer: a download comes base64-encoded, a third larger than the file.
var maxMCPBytes = library.MaxTranscriptBytes/3*4 + 1<<20

func (m *MCP) url() string {
	if m.URL != "" {
		return m.URL
	}
	return MCPEndpoint
}

// Call calls tool with args and decodes its structured result into out.
func (m *MCP) Call(ctx context.Context, tool string, args map[string]any, out any) error {
	res, err := m.post(ctx, "tools/call", map[string]any{"name": tool, "arguments": args})
	if err != nil {
		return err
	}
	var r struct {
		IsError           bool            `json:"isError"`
		StructuredContent json.RawMessage `json:"structuredContent"`
		Content           []struct {
			Type string `json:"type"`
			Text string `json:"text"`
		} `json:"content"`
	}
	if err := json.Unmarshal(res, &r); err != nil {
		return fmt.Errorf("drive mcp: %s: %w", tool, err)
	}
	var text strings.Builder
	for _, c := range r.Content {
		if c.Type == "text" {
			text.WriteString(c.Text)
		}
	}
	if r.IsError {
		return &ToolFailure{Text: strings.TrimSpace(text.String())}
	}
	body := r.StructuredContent
	if len(body) == 0 || string(body) == "null" {
		body = []byte(text.String())
	}
	if err := json.Unmarshal(body, out); err != nil {
		return fmt.Errorf("drive mcp: %s answered %.200q: %w", tool, body, err)
	}
	return nil
}

// post sends one JSON-RPC request and returns its result.
func (m *MCP) post(ctx context.Context, method string, params any) (json.RawMessage, error) {
	id := m.nextID.Add(1)
	msg := map[string]any{"jsonrpc": "2.0", "id": id, "method": method, "params": params}
	b, err := json.Marshal(msg)
	if err != nil {
		return nil, err
	}
	req, err := http.NewRequestWithContext(ctx, http.MethodPost, m.url(), bytes.NewReader(b))
	if err != nil {
		return nil, err
	}
	req.Header.Set("Content-Type", "application/json")
	req.Header.Set("Accept", "application/json, text/event-stream")
	resp, err := m.Client.Do(req)
	if err != nil {
		return nil, err
	}
	defer resp.Body.Close()
	body, err := io.ReadAll(io.LimitReader(resp.Body, maxMCPBytes+1))
	if resp.StatusCode < 200 || resp.StatusCode > 299 {
		return nil, &StatusError{Status: resp.StatusCode, Body: strings.TrimSpace(string(body[:min(len(body), 300)]))}
	}
	if err != nil {
		return nil, err
	}
	if int64(len(body)) > maxMCPBytes {
		return nil, fmt.Errorf("%w: a Drive MCP answer of more than %d bytes", library.ErrTooLarge, maxMCPBytes)
	}
	var msgs []json.RawMessage
	if strings.Contains(resp.Header.Get("Content-Type"), "text/event-stream") {
		sc := bufio.NewScanner(bytes.NewReader(body))
		sc.Buffer(make([]byte, 64<<10), int(maxMCPBytes)+1)
		for sc.Scan() {
			if data, ok := strings.CutPrefix(sc.Text(), "data:"); ok {
				msgs = append(msgs, json.RawMessage(strings.TrimSpace(data)))
			}
		}
	} else if len(bytes.TrimSpace(body)) > 0 {
		msgs = append(msgs, body)
	}
	for _, raw := range msgs {
		var r struct {
			ID     int64           `json:"id"`
			Result json.RawMessage `json:"result"`
			Error  *RPCError       `json:"error"`
		}
		if json.Unmarshal(raw, &r) != nil || r.ID != id {
			continue
		}
		if r.Error != nil {
			return nil, r.Error
		}
		return r.Result, nil
	}
	return nil, fmt.Errorf("drive mcp: no answer to %s", method)
}
