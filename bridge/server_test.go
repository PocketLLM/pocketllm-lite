package main

import (
	"bufio"
	"bytes"
	"crypto/rand"
	"encoding/base64"
	"encoding/binary"
	"encoding/json"
	"net"
	"net/http"
	"net/http/httptest"
	"os"
	"path/filepath"
	"strings"
	"testing"
	"time"
)

func newTestServer(t *testing.T) (*httptest.Server, *BridgeServer, string) {
	t.Helper()
	dir := t.TempDir()
	token := "blrp_test_secret_token_256bit_0123456789abcdef"
	bridge := NewBridgeServer(token, dir, "termux", true, false, 8, 12)
	ts := httptest.NewServer(bridge.Handler())
	t.Cleanup(func() {
		ts.Close()
		bridge.Close()
	})
	return ts, bridge, token
}

func doAuthReq(t *testing.T, method, url, token string, body any) *http.Response {
	t.Helper()
	var rdr *bytes.Reader
	if body != nil {
		b, err := json.Marshal(body)
		if err != nil {
			t.Fatal(err)
		}
		rdr = bytes.NewReader(b)
	} else {
		rdr = bytes.NewReader(nil)
	}
	req, err := http.NewRequest(method, url, rdr)
	if err != nil {
		t.Fatal(err)
	}
	if token != "" {
		req.Header.Set("Authorization", "Bearer "+token)
	}
	req.Header.Set("Content-Type", "application/json")
	resp, err := http.DefaultClient.Do(req)
	if err != nil {
		t.Fatal(err)
	}
	return resp
}

func TestAuthAndSecurityHeaders(t *testing.T) {
	ts, _, token := newTestServer(t)

	// 1. Missing token -> 401
	resp := doAuthReq(t, http.MethodGet, ts.URL+"/v1/health", "", nil)
	if resp.StatusCode != http.StatusUnauthorized {
		t.Fatalf("expected 401 without token, got %d", resp.StatusCode)
	}
	_ = resp.Body.Close()

	// 2. Evil Origin -> 403
	req, _ := http.NewRequest(http.MethodGet, ts.URL+"/v1/health", nil)
	req.Header.Set("Authorization", "Bearer "+token)
	req.Header.Set("Origin", "https://evil.example.com")
	resp, err := http.DefaultClient.Do(req)
	if err != nil {
		t.Fatal(err)
	}
	if resp.StatusCode != http.StatusForbidden {
		t.Fatalf("expected 403 for cross-origin request, got %d", resp.StatusCode)
	}
	_ = resp.Body.Close()

	// 3. DNS rebinding Host header -> 403
	req, _ = http.NewRequest(http.MethodGet, ts.URL+"/v1/health", nil)
	req.Host = "rebind.attacker.test:8765"
	req.Header.Set("Authorization", "Bearer "+token)
	resp, err = http.DefaultClient.Do(req)
	if err != nil {
		t.Fatal(err)
	}
	if resp.StatusCode != http.StatusForbidden {
		t.Fatalf("expected 403 for non-loopback Host header, got %d", resp.StatusCode)
	}
	_ = resp.Body.Close()

	// 4. Valid loopback + Bearer -> 200
	resp = doAuthReq(t, http.MethodGet, ts.URL+"/v1/health", token, nil)
	if resp.StatusCode != http.StatusOK {
		t.Fatalf("expected 200, got %d", resp.StatusCode)
	}
	var health map[string]any
	_ = json.NewDecoder(resp.Body).Decode(&health)
	_ = resp.Body.Close()
	if health["ok"] != true || health["backend"] != "termux" {
		t.Fatalf("unexpected health payload: %+v", health)
	}
}

func TestWorkspaceFilesPathContainmentAndArtifacts(t *testing.T) {
	ts, _, token := newTestServer(t)

	// Path traversal blocked
	resp := doAuthReq(t, http.MethodPost, ts.URL+"/v1/files/write", token, map[string]any{
		"sessionId": "agent-1",
		"path":      "../../outside.txt",
		"content":   "nope",
	})
	if resp.StatusCode != http.StatusForbidden {
		t.Fatalf("expected 403 on path traversal, got %d", resp.StatusCode)
	}
	_ = resp.Body.Close()

	// Valid write inside session workspace
	resp = doAuthReq(t, http.MethodPost, ts.URL+"/v1/files/write", token, map[string]any{
		"sessionId": "agent-1",
		"path":      "scripts/hello.txt",
		"content":   "line1\nline2\nline3\n",
	})
	if resp.StatusCode != http.StatusOK {
		t.Fatalf("expected 200 on write, got %d", resp.StatusCode)
	}
	_ = resp.Body.Close()

	// Bounded line read
	resp = doAuthReq(t, http.MethodPost, ts.URL+"/v1/files/read", token, map[string]any{
		"sessionId": "agent-1",
		"path":      "scripts/hello.txt",
		"startLine": 2,
		"endLine":   3,
	})
	if resp.StatusCode != http.StatusOK {
		t.Fatalf("expected 200 on read, got %d", resp.StatusCode)
	}
	var readRes map[string]any
	_ = json.NewDecoder(resp.Body).Decode(&readRes)
	_ = resp.Body.Close()
	if !strings.Contains(readRes["content"].(string), "2: line2") {
		t.Fatalf("unexpected read content: %+v", readRes)
	}

	// Artifact pull
	resp = doAuthReq(t, http.MethodGet, ts.URL+"/v1/artifacts?sessionId=agent-1&path=scripts/hello.txt", token, nil)
	if resp.StatusCode != http.StatusOK {
		t.Fatalf("expected 200 on artifact pull, got %d", resp.StatusCode)
	}
	var art map[string]any
	_ = json.NewDecoder(resp.Body).Decode(&art)
	_ = resp.Body.Close()
	decoded, _ := base64.StdEncoding.DecodeString(art["base64"].(string))
	if string(decoded) != "line1\nline2\nline3\n" {
		t.Fatalf("artifact content mismatch: %q", string(decoded))
	}
}

func TestSymlinkEscapeBlocked(t *testing.T) {
	outsideDir := t.TempDir()
	outsideFile := filepath.Join(outsideDir, "secret.txt")
	_ = os.WriteFile(outsideFile, []byte("secret"), 0o600)

	workspace := t.TempDir()
	linkPath := filepath.Join(workspace, "escape_link")
	if err := os.Symlink(outsideDir, linkPath); err != nil {
		t.Skip("symlinks unavailable without elevation on this OS")
	}
	if _, err := ResolveSafePath(workspace, "escape_link/secret.txt", false); err != ErrPathEscape {
		t.Fatalf("expected ErrPathEscape for symlink escape, got %v", err)
	}
}

func TestExecAndBackgroundJobLifecycle(t *testing.T) {
	ts, _, token := newTestServer(t)

	// Foreground command
	resp := doAuthReq(t, http.MethodPost, ts.URL+"/v1/exec", token, map[string]any{
		"sessionId": "agent-exec",
		"command":   "echo hello_blorple_bridge",
	})
	if resp.StatusCode != http.StatusOK {
		t.Fatalf("expected 200 on exec, got %d", resp.StatusCode)
	}
	var execRes ExecResponse
	_ = json.NewDecoder(resp.Body).Decode(&execRes)
	_ = resp.Body.Close()
	if execRes.ExitCode == nil || *execRes.ExitCode != 0 {
		t.Fatalf("expected exit 0, got %+v", execRes)
	}
	if !strings.Contains(execRes.Output, "hello_blorple_bridge") {
		t.Fatalf("expected stdout marker, got %q", execRes.Output)
	}

	// Background job + stop
	resp = doAuthReq(t, http.MethodPost, ts.URL+"/v1/exec", token, map[string]any{
		"sessionId":  "agent-exec",
		"title":      "Long sleep job",
		"command":    "sleep 10",
		"background": true,
	})
	if resp.StatusCode != http.StatusOK {
		t.Fatalf("expected 200 on background exec, got %d", resp.StatusCode)
	}
	var bgRes ExecResponse
	_ = json.NewDecoder(resp.Body).Decode(&bgRes)
	_ = resp.Body.Close()
	if bgRes.Status != "running" || bgRes.JobID == "" {
		t.Fatalf("expected running background job, got %+v", bgRes)
	}

	// Stop the job
	resp = doAuthReq(t, http.MethodPost, ts.URL+"/v1/jobs/"+bgRes.JobID+"/stop", token, nil)
	if resp.StatusCode != http.StatusOK {
		t.Fatalf("expected 200 on stop, got %d", resp.StatusCode)
	}
	var stopped JobInfo
	_ = json.NewDecoder(resp.Body).Decode(&stopped)
	_ = resp.Body.Close()
	if stopped.Status != "stopped" {
		t.Fatalf("expected stopped status, got %s", stopped.Status)
	}
}

func TestMultiSessionIsolationAndWebSocket(t *testing.T) {
	ts, _, token := newTestServer(t)

	// Create two independent sessions (one agent, one user)
	r1 := doAuthReq(t, http.MethodPost, ts.URL+"/v1/sessions", token, map[string]any{
		"label":     "Agent #1",
		"ownerType": "agent",
		"ownerId":   "chat-1",
	})
	var s1 SessionInfo
	_ = json.NewDecoder(r1.Body).Decode(&s1)
	_ = r1.Body.Close()

	r2 := doAuthReq(t, http.MethodPost, ts.URL+"/v1/sessions", token, map[string]any{
		"label":     "User Shell",
		"ownerType": "user",
	})
	var s2 SessionInfo
	_ = json.NewDecoder(r2.Body).Decode(&s2)
	_ = r2.Body.Close()

	if s1.ID == s2.ID || s1.Cwd == s2.Cwd {
		t.Fatalf("sessions must have isolated IDs and cwds: %+v vs %+v", s1, s2)
	}

	// Connect over raw WebSocket to s2 and send a command
	addr := strings.TrimPrefix(ts.URL, "http://")
	conn, err := net.DialTimeout("tcp", addr, 2*time.Second)
	if err != nil {
		t.Fatal(err)
	}
	defer conn.Close()

	keyBytes := make([]byte, 16)
	_, _ = rand.Read(keyBytes)
	wsKey := base64.StdEncoding.EncodeToString(keyBytes)
	reqStr := "GET /v1/sessions/" + s2.ID + "/ws?token=" + token + " HTTP/1.1\r\n" +
		"Host: " + addr + "\r\n" +
		"Upgrade: websocket\r\n" +
		"Connection: Upgrade\r\n" +
		"Sec-WebSocket-Key: " + wsKey + "\r\n" +
		"Sec-WebSocket-Version: 13\r\n\r\n"
	_, _ = conn.Write([]byte(reqStr))

	br := bufio.NewReader(conn)
	statusLine, err := br.ReadString('\n')
	if err != nil || !strings.Contains(statusLine, "101") {
		t.Fatalf("expected 101 switching protocols, got %q err=%v", statusLine, err)
	}
	for {
		line, err := br.ReadString('\n')
		if err != nil {
			t.Fatal(err)
		}
		if line == "\r\n" {
			break
		}
	}

	// Send masked text frame with JSON input command
	payload := []byte(`{"type":"input","data":"echo ws_roundtrip_ok\n"}`)
	var frame bytes.Buffer
	frame.WriteByte(0x81) // FIN + text
	if len(payload) < 126 {
		frame.WriteByte(0x80 | byte(len(payload)))
	} else {
		frame.WriteByte(0x80 | 126)
		_ = binary.Write(&frame, binary.BigEndian, uint16(len(payload)))
	}
	mask := [4]byte{0x12, 0x34, 0x56, 0x78}
	frame.Write(mask[:])
	for i, b := range payload {
		frame.WriteByte(b ^ mask[i%4])
	}
	_, _ = conn.Write(frame.Bytes())

	// Read frames until we see ws_roundtrip_ok
	_ = conn.SetReadDeadline(time.Now().Add(4 * time.Second))
	found := false
	for i := 0; i < 15; i++ {
		var hdr [2]byte
		if _, err := br.Read(hdr[:]); err != nil {
			break
		}
		ln := int(hdr[1] & 0x7F)
		if ln == 126 {
			var ext [2]byte
			_, _ = br.Read(ext[:])
			ln = int(binary.BigEndian.Uint16(ext[:]))
		}
		buf := make([]byte, ln)
		n := 0
		for n < ln {
			k, err := br.Read(buf[n:])
			if err != nil {
				break
			}
			n += k
		}
		if strings.Contains(string(buf), "ws_roundtrip_ok") {
			found = true
			break
		}
	}
	if !found {
		t.Fatalf("did not receive expected output over WebSocket PTY stream")
	}

	// Delete session cleanly
	delResp := doAuthReq(t, http.MethodDelete, ts.URL+"/v1/sessions/"+s1.ID, token, nil)
	if delResp.StatusCode != http.StatusOK {
		t.Fatalf("expected 200 deleting session, got %d", delResp.StatusCode)
	}
	_ = delResp.Body.Close()
}
