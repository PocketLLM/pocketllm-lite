package main

import (
	"crypto/rand"
	"encoding/hex"
	"encoding/json"
	"errors"
	"fmt"
	"io"
	"os"
	"path/filepath"
	"sync"
	"time"
)

type PTYProcess interface {
	io.ReadWriteCloser
	Resize(cols, rows int) error
	Wait() (int, error)
}

type SessionInfo struct {
	ID        string    `json:"id"`
	Label     string    `json:"label"`
	OwnerType string    `json:"ownerType"` // "user" | "agent"
	OwnerID   string    `json:"ownerId"`
	Cwd       string    `json:"cwd"`
	Status    string    `json:"status"` // "running" | "exited"
	ExitCode  *int      `json:"exitCode,omitempty"`
	Cols      int       `json:"cols"`
	Rows      int       `json:"rows"`
	CreatedAt time.Time `json:"createdAt"`
}

type TerminalSession struct {
	mu          sync.Mutex
	info        SessionInfo
	pty         PTYProcess
	scrollback  []byte
	maxScroll   int
	subscribers map[chan []byte]struct{}
	closed      bool
}

func (s *TerminalSession) Snapshot() SessionInfo {
	s.mu.Lock()
	defer s.mu.Unlock()
	return s.info
}

func (s *TerminalSession) AppendOutput(chunk []byte) {
	if len(chunk) == 0 {
		return
	}
	cp := make([]byte, len(chunk))
	copy(cp, chunk)

	s.mu.Lock()
	s.scrollback = append(s.scrollback, cp...)
	if len(s.scrollback) > s.maxScroll {
		s.scrollback = s.scrollback[len(s.scrollback)-s.maxScroll:]
	}
	subs := make([]chan []byte, 0, len(s.subscribers))
	for ch := range s.subscribers {
		subs = append(subs, ch)
	}
	s.mu.Unlock()

	for _, ch := range subs {
		select {
		case ch <- cp:
		default:
			// Drop if slow consumer is backed up; scrollback retains history.
		}
	}
}

func (s *TerminalSession) Subscribe() (initial []byte, ch chan []byte, unsubscribe func()) {
	ch = make(chan []byte, 64)
	s.mu.Lock()
	initial = make([]byte, len(s.scrollback))
	copy(initial, s.scrollback)
	s.subscribers[ch] = struct{}{}
	s.mu.Unlock()

	unsubscribe = func() {
		s.mu.Lock()
		delete(s.subscribers, ch)
		s.mu.Unlock()
	}
	return initial, ch, unsubscribe
}

func (s *TerminalSession) WriteInput(data []byte) error {
	s.mu.Lock()
	pty := s.pty
	closed := s.closed
	s.mu.Unlock()
	if closed || pty == nil {
		return errors.New("session is closed")
	}
	_, err := pty.Write(data)
	return err
}

func (s *TerminalSession) Resize(cols, rows int) error {
	if cols <= 0 {
		cols = 80
	}
	if rows <= 0 {
		rows = 24
	}
	s.mu.Lock()
	s.info.Cols = cols
	s.info.Rows = rows
	pty := s.pty
	s.mu.Unlock()
	if pty != nil {
		return pty.Resize(cols, rows)
	}
	return nil
}

func (s *TerminalSession) Close() error {
	s.mu.Lock()
	if s.closed {
		s.mu.Unlock()
		return nil
	}
	s.closed = true
	pty := s.pty
	if s.info.Status == "running" {
		s.info.Status = "exited"
	}
	s.mu.Unlock()
	if pty != nil {
		return pty.Close()
	}
	return nil
}

type SessionManager struct {
	mu            sync.RWMutex
	workspaceRoot string
	maxSessions   int
	allowBroad    bool
	sessions      map[string]*TerminalSession
}

func NewSessionManager(workspaceRoot string, maxSessions int, allowBroad bool) *SessionManager {
	if maxSessions <= 0 {
		maxSessions = 8
	}
	return &SessionManager{
		workspaceRoot: workspaceRoot,
		maxSessions:   maxSessions,
		allowBroad:    allowBroad,
		sessions:      make(map[string]*TerminalSession),
	}
}

type CreateSessionRequest struct {
	ID        string `json:"id,omitempty"`
	Label     string `json:"label,omitempty"`
	OwnerType string `json:"ownerType,omitempty"`
	OwnerID   string `json:"ownerId,omitempty"`
	Cwd       string `json:"cwd,omitempty"`
	Cols      int    `json:"cols,omitempty"`
	Rows      int    `json:"rows,omitempty"`
}

func (m *SessionManager) Create(req CreateSessionRequest) (*TerminalSession, error) {
	m.mu.Lock()
	runningCount := 0
	for _, s := range m.sessions {
		if s.Snapshot().Status == "running" {
			runningCount++
		}
	}
	if runningCount >= m.maxSessions {
		m.mu.Unlock()
		return nil, fmt.Errorf("maximum concurrent terminal sessions (%d) reached", m.maxSessions)
	}

	id := req.ID
	if id == "" {
		id = "sh_" + randomHex(6)
	}
	if existing, ok := m.sessions[id]; ok && existing.Snapshot().Status == "running" {
		m.mu.Unlock()
		return existing, nil
	}
	m.mu.Unlock()

	ownerType := req.OwnerType
	if ownerType != "agent" {
		ownerType = "user"
	}
	label := req.Label
	if label == "" {
		if ownerType == "agent" {
			label = "Agent shell"
		} else {
			label = "Terminal"
		}
	}
	cols := req.Cols
	if cols <= 0 {
		cols = 80
	}
	rows := req.Rows
	if rows <= 0 {
		rows = 24
	}

	var cwd string
	var err error
	if req.Cwd != "" {
		cwd, err = ResolveSafePath(m.workspaceRoot, req.Cwd, m.allowBroad)
		if err != nil {
			return nil, err
		}
	} else {
		relDir := filepath.Join("sessions", id)
		cwd, err = ResolveSafePath(m.workspaceRoot, relDir, false)
		if err != nil {
			return nil, err
		}
	}
	if err := os.MkdirAll(cwd, 0o755); err != nil {
		return nil, err
	}

	env := []string{
		"TERM=xterm-256color",
		"COLORTERM=truecolor",
		"BLORPLE_SESSION_ID=" + id,
		"BLORPLE_OWNER_TYPE=" + ownerType,
		"BLORPLE_WORKSPACE=" + cwd,
	}
	ptyProc, err := startPTYProcess(cwd, env, cols, rows)
	if err != nil {
		return nil, err
	}

	sess := &TerminalSession{
		info: SessionInfo{
			ID:        id,
			Label:     label,
			OwnerType: ownerType,
			OwnerID:   req.OwnerID,
			Cwd:       cwd,
			Status:    "running",
			Cols:      cols,
			Rows:      rows,
			CreatedAt: time.Now().UTC(),
		},
		pty:         ptyProc,
		maxScroll:   64 * 1024,
		subscribers: make(map[chan []byte]struct{}),
	}

	m.mu.Lock()
	m.sessions[id] = sess
	m.mu.Unlock()

	go m.pumpSession(sess)
	return sess, nil
}

func (m *SessionManager) pumpSession(sess *TerminalSession) {
	buf := make([]byte, 4096)
	for {
		n, err := sess.pty.Read(buf)
		if n > 0 {
			sess.AppendOutput(buf[:n])
		}
		if err != nil {
			break
		}
	}
	exitCode, _ := sess.pty.Wait()
	sess.mu.Lock()
	sess.info.Status = "exited"
	sess.info.ExitCode = &exitCode
	sess.closed = true
	sess.mu.Unlock()
}

func (m *SessionManager) Get(id string) (*TerminalSession, bool) {
	m.mu.RLock()
	defer m.mu.RUnlock()
	s, ok := m.sessions[id]
	return s, ok
}

func (m *SessionManager) List() []SessionInfo {
	m.mu.RLock()
	defer m.mu.RUnlock()
	out := make([]SessionInfo, 0, len(m.sessions))
	for _, s := range m.sessions {
		out = append(out, s.Snapshot())
	}
	return out
}

func (m *SessionManager) Delete(id string) error {
	m.mu.Lock()
	sess, ok := m.sessions[id]
	if ok {
		delete(m.sessions, id)
	}
	m.mu.Unlock()
	if !ok {
		return errors.New("session not found")
	}
	return sess.Close()
}

func (m *SessionManager) CloseAll() {
	m.mu.Lock()
	all := make([]*TerminalSession, 0, len(m.sessions))
	for _, s := range m.sessions {
		all = append(all, s)
	}
	m.sessions = make(map[string]*TerminalSession)
	m.mu.Unlock()
	for _, s := range all {
		_ = s.Close()
	}
}

func (m *SessionManager) ActiveCount() int {
	m.mu.RLock()
	defer m.mu.RUnlock()
	n := 0
	for _, s := range m.sessions {
		if s.Snapshot().Status == "running" {
			n++
		}
	}
	return n
}

func randomHex(numBytes int) string {
	b := make([]byte, numBytes)
	_, _ = rand.Read(b)
	return hex.EncodeToString(b)
}

type wsClientFrame struct {
	Type string `json:"type"`
	Data string `json:"data,omitempty"`
	Cols int    `json:"cols,omitempty"`
	Rows int    `json:"rows,omitempty"`
}

type wsServerFrame struct {
	Type     string `json:"type"`
	Data     string `json:"data,omitempty"`
	Status   string `json:"status,omitempty"`
	ExitCode *int   `json:"exitCode,omitempty"`
}

func serveSessionWS(ws *WSConn, sess *TerminalSession) {
	defer ws.Close()
	initial, ch, unsub := sess.Subscribe()
	defer unsub()

	if len(initial) > 0 {
		b, _ := json.Marshal(wsServerFrame{Type: "output", Data: string(initial)})
		_ = ws.WriteText(string(b))
	}

	done := make(chan struct{})
	go func() {
		defer close(done)
		for chunk := range ch {
			b, _ := json.Marshal(wsServerFrame{Type: "output", Data: string(chunk)})
			if err := ws.WriteText(string(b)); err != nil {
				return
			}
		}
	}()

	for {
		opcode, payload, err := ws.ReadMessage()
		if err != nil {
			break
		}
		if opcode == wsOpBinary {
			_ = sess.WriteInput(payload)
			continue
		}
		if opcode == wsOpText {
			var frame wsClientFrame
			if json.Unmarshal(payload, &frame) == nil && frame.Type != "" {
				switch frame.Type {
				case "input":
					_ = sess.WriteInput([]byte(frame.Data))
				case "resize":
					_ = sess.Resize(frame.Cols, frame.Rows)
				}
			} else {
				_ = sess.WriteInput(payload)
			}
		}
	}
}
