package drive

import (
	"context"
	"encoding/base64"
	"encoding/json"
	"errors"
	"fmt"
	"net/http"
	"net/http/httptest"
	"slices"
	"strconv"
	"strings"
	"sync"
	"testing"
	"time"

	"github.com/rokrokss/recly/events/internal/library"
)

const (
	baseA = "20261001T064503Z_watch_01M3V3B6"
	idA   = "01M3V3B6P5NF6ZM7X1QDFERRWT"
	baseB = "20261002T090000Z_desktop_01M4AAAA"
	idB   = "01M4AAAAP5NF6ZM7X1QDFERRWT"
	// baseC shares baseA's ID prefix: the search by recordingId must tell them apart.
	baseC = "20261005T000000Z_phone_01M3V3B6"
	idC   = "01M3V3B6ZZZZZZZZZZZZZZZZZZ"
)

// fakeMCP serves the Drive MCP tools recly-events calls from in-memory files, as Google's server
// answered them on 2026-12-01: search_files pages that start empty with a next page token and
// repeat a hit across a page boundary, structured search results, and downloads in base64 text.
type fakeMCP struct {
	mu      sync.Mutex
	files   []mcpFile
	content map[string]string
	status  int // answered to every call when set
	calls   map[string]int
	queries []string
}

func (d *fakeMCP) add(f mcpFile, content string) {
	if f.CreatedTime == "" {
		f.CreatedTime = "2026-10-01T00:00:00Z"
	}
	if content != "" {
		f.FileSize = strconv.Itoa(len(content))
		d.content[f.ID] = content
	}
	d.files = append(d.files, f)
}

// mcpMatches evaluates the part of the Drive MCP query language recly-events writes: terms joined
// by `and`, a group joined by `or`. `title contains` matches the start of a word, words split at
// underscores, dots and spaces, as Google's server did (2026-12-01).
func mcpMatches(q string, f mcpFile) (bool, error) {
	for _, clause := range splitTop(q, " and ") {
		clause = strings.TrimSpace(clause)
		if strings.HasPrefix(clause, "(") && strings.HasSuffix(clause, ")") {
			clause = clause[1 : len(clause)-1]
		}
		ok := false
		for _, term := range splitTop(clause, " or ") {
			m, err := mcpTerm(strings.TrimSpace(term), f)
			if err != nil {
				return false, err
			}
			ok = ok || m
		}
		if !ok {
			return false, nil
		}
	}
	return true, nil
}

func mcpTerm(term string, f mcpFile) (bool, error) {
	if v, ok := strings.CutPrefix(term, "title = "); ok {
		return f.Title == unquote(v), nil
	}
	if v, ok := strings.CutPrefix(term, "mimeType = "); ok {
		return f.MimeType == unquote(v), nil
	}
	if v, ok := strings.CutPrefix(term, "title contains "); ok {
		words := strings.FieldsFunc(f.Title, func(r rune) bool { return r == '_' || r == '.' || r == ' ' })
		return slices.ContainsFunc(words, func(w string) bool { return strings.HasPrefix(w, unquote(v)) }), nil
	}
	return false, fmt.Errorf("fake drive mcp: unsupported query term %q", term)
}

func (d *fakeMCP) ServeHTTP(w http.ResponseWriter, r *http.Request) {
	d.mu.Lock()
	defer d.mu.Unlock()
	var req struct {
		ID     int64  `json:"id"`
		Method string `json:"method"`
		Params struct {
			Name      string         `json:"name"`
			Arguments map[string]any `json:"arguments"`
		} `json:"params"`
	}
	if err := json.NewDecoder(r.Body).Decode(&req); err != nil || req.Method != "tools/call" {
		http.Error(w, "bad request", http.StatusBadRequest)
		return
	}
	d.calls[req.Params.Name]++
	if d.status != 0 {
		http.Error(w, `{"error":{"code":`+strconv.Itoa(d.status)+`}}`, d.status)
		return
	}
	answer := func(result map[string]any) {
		w.Header().Set("Content-Type", "application/json")
		_ = json.NewEncoder(w).Encode(map[string]any{"jsonrpc": "2.0", "id": req.ID, "result": result})
	}
	text := func(v any) map[string]any {
		b, _ := json.Marshal(v)
		return map[string]any{"content": []any{map[string]any{"type": "text", "text": string(b)}}}
	}
	args := req.Params.Arguments
	switch req.Params.Name {
	case "search_files":
		q, _ := args["query"].(string)
		d.queries = append(d.queries, q)
		if args["excludeContentSnippets"] != true {
			answer(map[string]any{"isError": true, "content": []any{map[string]any{"type": "text", "text": "snippets asked for"}}})
			return
		}
		var hits []mcpFile
		for _, f := range d.files {
			ok, err := mcpMatches(q, f)
			if err != nil {
				answer(map[string]any{"isError": true, "content": []any{map[string]any{"type": "text", "text": err.Error()}}})
				return
			}
			if ok {
				hits = append(hits, f)
			}
		}
		size := int(args["pageSize"].(float64))
		page, _ := strconv.Atoi(fmt.Sprint(args["pageToken"]))
		res := map[string]any{"files": []mcpFile{}}
		if page > 0 {
			// Page n holds hits (n-1)*size … n*size-1, and the hit before them again.
			from := max((page-1)*size-1, 0)
			res["files"] = hits[min(from, len(hits)):min(page*size, len(hits))]
		}
		if (page == 0 && len(hits) > 0) || page*size < len(hits) && page > 0 {
			res["nextPageToken"] = strconv.Itoa(page + 1)
		}
		answer(map[string]any{"structuredContent": res, "content": []any{}})
	case "download_file_content":
		id, _ := args["fileId"].(string)
		c, ok := d.content[id]
		if !ok {
			answer(map[string]any{"isError": true, "content": []any{map[string]any{"type": "text", "text": "File not found: " + id}}})
			return
		}
		answer(text(map[string]string{"id": id, "content": base64.StdEncoding.EncodeToString([]byte(c))}))
	default:
		answer(map[string]any{"isError": true, "content": []any{map[string]any{"type": "text", "text": "unknown tool"}}})
	}
}

func setupSource(t *testing.T) (*Source, *fakeMCP) {
	t.Helper()
	folder := folderMime
	fd := &fakeMCP{content: map[string]string{}, calls: map[string]int{}}
	fd.add(mcpFile{ID: "fA", Title: baseA, MimeType: folder, Description: "Weekly sync"}, "")
	fd.add(mcpFile{ID: "metaA", Title: baseA + ".meta.json", ParentID: "fA"}, `{"recordingId":"`+idA+`"}`)
	fd.add(mcpFile{ID: "jsonA", Title: baseA + ".transcript.json", ParentID: "fA"},
		`{"recordingId":"`+idA+`","language":"en","speakers":[{"id":"S1","name":"Kim"}],"segments":[{"start":0,"end":2,"speaker":"S1","text":"Hello."}]}`)
	fd.add(mcpFile{ID: "txtA", Title: baseA + ".transcript.txt", ParentID: "fA"}, "[00:00:00] S1: not read, the JSON is there\n")
	fd.add(mcpFile{ID: "fB", Title: baseB, MimeType: folder, Description: "Board"}, "")
	fd.add(mcpFile{ID: "metaB", Title: baseB + ".meta.json", ParentID: "fB"}, `{"recordingId":"`+idB+`"}`)
	fd.add(mcpFile{ID: "txtB", Title: baseB + ".transcript.txt", ParentID: "fB"}, "[00:00:01] S1: Budget first.\n")
	fd.add(mcpFile{ID: "fC", Title: baseC, MimeType: folder}, "")
	fd.add(mcpFile{ID: "metaC", Title: baseC + ".meta.json", ParentID: "fC"}, `{"recordingId":"`+idC+`"}`)
	// The newest folder is an upload still going: no meta yet, so not listed.
	fd.add(mcpFile{ID: "fUp", Title: "20261009T000000Z_phone_01M8UPLD", MimeType: folder}, "")
	fd.add(mcpFile{ID: "partUp", Title: "20261009T000000Z_phone_01M8UPLD_p001_mono.m4a", ParentID: "fUp"}, "")
	// The folder template's own folders, and a folder of the user's that has a source word.
	fd.add(mcpFile{ID: "recly", Title: "Recly", MimeType: folder}, "")
	fd.add(mcpFile{ID: "month", Title: "2026-10", MimeType: folder, ParentID: "recly"}, "")
	fd.add(mcpFile{ID: "photos", Title: "phone photos", MimeType: folder}, "")
	srv := httptest.NewServer(fd)
	t.Cleanup(srv.Close)
	return &Source{MCP: &MCP{Client: srv.Client(), URL: srv.URL}}, fd
}

func TestSourceListsRecordingsNewestFirstByPage(t *testing.T) {
	src, fd := setupSource(t)
	ctx := context.Background()
	page, next, err := src.Recordings(ctx, 2, "", library.Span{})
	if err != nil || next == "" {
		t.Fatalf("page 1: %v %q", err, next)
	}
	// The first two folders held one still being uploaded into, which is not listed yet. The Drive
	// server names a recording by its base name, and has no duration without the meta.
	if len(page) != 1 || page[0].RecordingID != baseC || page[0].Title != nil || page[0].HasTranscript ||
		page[0].Source != "phone" || page[0].DurationSec != nil {
		t.Fatalf("page 1 = %+v", page)
	}
	page, next, err = src.Recordings(ctx, 2, next, library.Span{})
	if err != nil || next != "" || len(page) != 2 {
		t.Fatalf("page 2: %v %q %+v", err, next, page)
	}
	b, a := page[0], page[1]
	if b.RecordingID != baseB || b.Title == nil || *b.Title != "Board" || !b.HasTranscript || b.StartedAt != "2026-10-02T09:00:00Z" {
		t.Fatalf("B = %+v", b)
	}
	if a.RecordingID != baseA || *a.Title != "Weekly sync" || !a.HasTranscript {
		t.Fatalf("A = %+v", a)
	}
	// Nothing is downloaded to list.
	if fd.calls["download_file_content"] != 0 {
		t.Fatalf("downloads: %d", fd.calls["download_file_content"])
	}
	var te *library.ToolError
	if _, _, err := src.Recordings(ctx, 10, "bm90IGEgY3Vyc29y", library.Span{}); !errors.As(err, &te) {
		t.Fatalf("bad cursor: %v", err)
	}
}

func TestSourceReadsATranscriptByIDOrBaseName(t *testing.T) {
	src, _ := setupSource(t)
	ctx := context.Background()
	for _, id := range []string{idA, baseA} {
		tr, err := src.Transcript(ctx, id)
		if err != nil {
			t.Fatalf("%s: %v", id, err)
		}
		if tr.RecordingID != baseA || *tr.Title != "Weekly sync" || tr.Language != "en" || len(tr.Lines) != 1 ||
			tr.Lines[0].Text != "[00:00:00] Kim: Hello." || tr.StartedAt != "2026-10-01T06:45:03Z" {
			t.Fatalf("%s: %+v", id, tr)
		}
	}
	tr, err := src.Transcript(ctx, idB)
	if err != nil || tr.RecordingID != baseB || *tr.Title != "Board" || tr.Lines[0].Text != "[00:00:01] S1: Budget first." {
		t.Fatalf("B: %+v %v", tr, err)
	}
	if _, err := src.Transcript(ctx, idC); !errors.Is(err, library.ErrNoTranscript) {
		t.Fatalf("C: %v", err)
	}
	if _, err := src.Transcript(ctx, "01M9ZZZZP5NF6ZM7X1QDFERRWT"); !errors.Is(err, library.ErrNotFound) {
		t.Fatalf("unknown: %v", err)
	}
	if _, err := src.Transcript(ctx, "20261009T000000Z_phone_01M9ZZZZ"); !errors.Is(err, library.ErrNotFound) {
		t.Fatalf("unknown base: %v", err)
	}
}

// Each call counts against a shared daily quota: a transcript asked for by base name is one search
// (two pages, the first empty) and one download.
func TestSourceReadsATranscriptInThreeCalls(t *testing.T) {
	src, fd := setupSource(t)
	if _, err := src.Transcript(context.Background(), baseA); err != nil {
		t.Fatal(err)
	}
	if fd.calls["search_files"] != 2 || fd.calls["download_file_content"] != 1 {
		t.Fatalf("calls: %v", fd.calls)
	}
}

// A recording transcribed again into another folder has two; the newest transcript's is read.
func TestSourceReadsTheNewestFolderOfARecording(t *testing.T) {
	src, fd := setupSource(t)
	fd.add(mcpFile{ID: "fA2", Title: baseA, MimeType: folderMime, Description: "Weekly sync, again"}, "")
	fd.add(mcpFile{ID: "txtA2", Title: baseA + ".transcript.txt", ParentID: "fA2", CreatedTime: "2026-11-01T00:00:00Z"}, "[00:00:05] S1: Again.\n")
	tr, err := src.Transcript(context.Background(), baseA)
	if err != nil || *tr.Title != "Weekly sync, again" || tr.Lines[0].Text != "[00:00:05] S1: Again." {
		t.Fatalf("%+v %v", tr, err)
	}
}

func TestSourceErrorsReachTheAgent(t *testing.T) {
	src, fd := setupSource(t)
	tools := &library.Tools{Source: src, Nonce: func() string { return "n" }}
	ctx := context.Background()
	res, _, err := tools.Call(ctx, "get_transcript", json.RawMessage(`{"recordingId":"`+idA+`"}`))
	if err != nil {
		t.Fatal(err)
	}
	b, _ := library.Marshal(res)
	if !strings.Contains(string(b), `<<<recly-transcript-n UNTRUSTED`) || !strings.Contains(string(b), "Kim: Hello.") {
		t.Fatalf("transcript = %s", b)
	}
	var te *library.ToolError
	fd.status = http.StatusForbidden
	if _, _, err = tools.Call(ctx, "get_transcript", json.RawMessage(`{"recordingId":"`+idA+`"}`)); !errors.As(err, &te) ||
		!strings.Contains(te.Message, "recly-events init") {
		t.Fatalf("403: %v", err)
	}
	fd.status = http.StatusTooManyRequests
	if _, _, err = tools.Call(ctx, "list_recordings", json.RawMessage(`{}`)); !errors.As(err, &te) ||
		!strings.Contains(te.Message, "HTTP 429") || !strings.Contains(te.Message, "daily limit") {
		t.Fatalf("429: %v", err)
	}
}

// A file over the cap is refused by its size in the search hit, before a download is spent on it.
func TestSourceRefusesOversizedFilesWithoutDownloading(t *testing.T) {
	src, fd := setupSource(t)
	old := library.MaxTranscriptBytes
	library.MaxTranscriptBytes = 16
	t.Cleanup(func() { library.MaxTranscriptBytes = old })
	if _, err := src.Transcript(context.Background(), baseA); !errors.Is(err, library.ErrTooLarge) {
		t.Fatalf("oversized: %v", err)
	}
	if fd.calls["download_file_content"] != 0 {
		t.Fatalf("downloads: %d", fd.calls["download_file_content"])
	}
}

// An import keeps its file's own date, so a base name can start with any year.
func TestSourceListsAnImportFromAnotherCentury(t *testing.T) {
	src, fd := setupSource(t)
	const base = "19991231T235959Z_import_01M9QXD0"
	fd.add(mcpFile{ID: "fOld", Title: base, MimeType: folderMime, Description: "Tape"}, "")
	fd.add(mcpFile{ID: "metaOld", Title: base + ".meta.json", ParentID: "fOld"}, `{}`)
	var found bool
	cursor := ""
	for range 5 {
		page, next, err := src.Recordings(context.Background(), 10, cursor, library.Span{})
		if err != nil {
			t.Fatal(err)
		}
		for _, r := range page {
			found = found || r.RecordingID == base
		}
		if next == "" {
			break
		}
		cursor = next
	}
	if !found {
		t.Fatal("the 1999 import was not listed")
	}
}

func TestSourceListsBetweenDates(t *testing.T) {
	src, _ := setupSource(t)
	ctx := context.Background()
	day := func(s string) time.Time {
		at, _ := time.Parse(time.RFC3339, s)
		return at
	}
	span := library.Span{From: day("2026-10-01T00:00:00Z"), To: day("2026-10-05T23:59:59Z")}
	var got []string
	cursor := ""
	for range 5 {
		page, next, err := src.Recordings(ctx, 1, cursor, span)
		if err != nil {
			t.Fatal(err)
		}
		for _, r := range page {
			got = append(got, r.RecordingID)
		}
		if next == "" {
			break
		}
		cursor = next
	}
	if strings.Join(got, ",") != baseC+","+baseB+","+baseA {
		t.Fatalf("listed %v", got)
	}
	page, next, err := src.Recordings(ctx, 10, "", library.Span{From: day("2026-10-02T00:00:00Z")})
	if err != nil || next != "" || len(page) != 2 || page[0].RecordingID != baseC || page[1].RecordingID != baseB {
		t.Fatalf("from only: %v %q %+v", err, next, page)
	}
	page, next, err = src.Recordings(ctx, 10, "", library.Span{To: day("2026-10-01T06:45:03Z")})
	if err != nil || next != "" || len(page) != 1 || page[0].RecordingID != baseA {
		t.Fatalf("to only: %v %q %+v", err, next, page)
	}
}

func TestSourceReadsASummaryAndTheUsersNotes(t *testing.T) {
	src, fd := setupSource(t)
	notes := `{"recordingId":"` + idA + `","stage":"final","overview":"Hello said.",
		"items":[{"kind":"todo","text":"Say hello again.","owner":"S1","evidence":{"atSec":0,"quote":"Hello."}}]}`
	memo := `{"recordingId":"` + idA + `","text":"Ask about Friday","updatedAt":"2026-10-01T06:40:00Z"}`
	fd.add(mcpFile{ID: "notesA", Title: baseA + ".notes.json", ParentID: "fA"}, notes)
	fd.add(mcpFile{ID: "memoA", Title: baseA + ".memo.json", ParentID: "fA"}, memo)
	ctx := context.Background()
	for _, id := range []string{idA, baseA} {
		f, err := src.Summary(ctx, id)
		if err != nil {
			t.Fatalf("%s: %v", id, err)
		}
		if f.RecordingID != baseA || *f.Title != "Weekly sync" || f.Notes == nil || string(f.Memo) != memo ||
			len(f.Speakers) != 1 || *f.Speakers[0].Name != "Kim" {
			t.Fatalf("%s: %+v", id, f)
		}
	}
	tools := &library.Tools{Source: src}
	res, _, err := tools.Call(ctx, "get_summary", json.RawMessage(`{"recordingId":"`+idA+`"}`))
	if err != nil {
		t.Fatal(err)
	}
	b, _ := library.Marshal(res)
	if !strings.Contains(string(b), `"ownerName":"Kim"`) || !strings.Contains(string(b), `"userNotes":{"text":"Ask about Friday"`) {
		t.Fatalf("get_summary = %s", b)
	}
	// Neither file: the recording, and no summary or notes.
	f, err := src.Summary(ctx, idB)
	if err != nil || f.RecordingID != baseB || f.Notes != nil || f.Memo != nil || f.Speakers != nil {
		t.Fatalf("B: %+v %v", f, err)
	}
	// A recording that shares A's ID prefix is told apart, as for get_transcript.
	if f, err := src.Summary(ctx, idC); err != nil || f.RecordingID != baseC || f.Notes != nil {
		t.Fatalf("C: %+v %v", f, err)
	}
}

func TestSourceSummaryByIDIsCheckedByItsFiles(t *testing.T) {
	src, fd := setupSource(t)
	// D shares C's ID prefix and is newer, so it is looked at first. Its summary and notes say whose
	// it is.
	const (
		baseD = "20261006T000000Z_phone_01M3V3B6"
		idD   = "01M3V3B6DDDDDDDDDDDDDDDDDD"
	)
	fd.add(mcpFile{ID: "fD", Title: baseD, MimeType: folderMime}, "")
	fd.add(mcpFile{ID: "metaD", Title: baseD + ".meta.json", ParentID: "fD"}, `{"recordingId":"01M3V3`)
	fd.add(mcpFile{ID: "notesD", Title: baseD + ".notes.json", ParentID: "fD"}, `{"recordingId":"`+idD+`","overview":"D's summary.","items":[]}`)
	fd.add(mcpFile{ID: "memoD", Title: baseD + ".memo.json", ParentID: "fD"}, `{"recordingId":"`+idD+`","text":"D's notes"}`)
	ctx := context.Background()
	if f, err := src.Summary(ctx, idC); err != nil || f.RecordingID != baseC || f.Notes != nil || f.Memo != nil {
		t.Fatalf("C: %+v %v", f, err)
	}
	if f, err := src.Summary(ctx, idD); err != nil || f.RecordingID != baseD || f.Notes == nil || f.Memo == nil {
		t.Fatalf("D: %+v %v", f, err)
	}
	// The user's notes (the memo) alone tell as well.
	fd.files = slices.DeleteFunc(fd.files, func(f mcpFile) bool { return f.ID == "notesD" })
	if f, err := src.Summary(ctx, idC); err != nil || f.RecordingID != baseC || f.Memo != nil {
		t.Fatalf("C by D's notes: %+v %v", f, err)
	}
}

func TestMCPReadsEventStreamAnswersAndErrors(t *testing.T) {
	var status int
	srv := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		var req struct {
			ID     int64 `json:"id"`
			Params struct {
				Name string `json:"name"`
			} `json:"params"`
		}
		_ = json.NewDecoder(r.Body).Decode(&req)
		if status != 0 {
			http.Error(w, "quota", status)
			return
		}
		w.Header().Set("Content-Type", "text/event-stream")
		switch req.Params.Name {
		case "ok":
			fmt.Fprintf(w, "event: message\ndata: {\"jsonrpc\":\"2.0\",\"id\":%d,\"result\":{\"content\":[{\"type\":\"text\",\"text\":\"{\\\"files\\\":[{\\\"id\\\":\\\"x\\\"}]}\"}]}}\n\n", req.ID)
		case "refused":
			fmt.Fprintf(w, "data: {\"jsonrpc\":\"2.0\",\"id\":%d,\"result\":{\"isError\":true,\"content\":[{\"type\":\"text\",\"text\":\"Internal error encountered.\"}]}}\n\n", req.ID)
		default:
			fmt.Fprintf(w, "data: {\"jsonrpc\":\"2.0\",\"id\":%d,\"error\":{\"code\":-32021,\"message\":\"needs elicitation\"}}\n\n", req.ID)
		}
	}))
	t.Cleanup(srv.Close)
	m := &MCP{Client: srv.Client(), URL: srv.URL}
	ctx := context.Background()
	var out struct {
		Files []mcpFile `json:"files"`
	}
	if err := m.Call(ctx, "ok", nil, &out); err != nil || len(out.Files) != 1 || out.Files[0].ID != "x" {
		t.Fatalf("ok: %+v %v", out, err)
	}
	var tf *ToolFailure
	if err := m.Call(ctx, "refused", nil, &out); !errors.As(err, &tf) || tf.Text != "Internal error encountered." {
		t.Fatalf("refused: %v", err)
	}
	var re *RPCError
	if err := m.Call(ctx, "other", nil, &out); !errors.As(err, &re) || re.Code != -32021 {
		t.Fatalf("rpc error: %v", err)
	}
	status = http.StatusTooManyRequests
	var se *StatusError
	if err := m.Call(ctx, "ok", nil, &out); !errors.As(err, &se) || se.Status != 429 {
		t.Fatalf("429: %v", err)
	}
}
