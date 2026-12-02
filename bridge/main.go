package main

import (
	"context"
	"flag"
	"fmt"
	"log"
	"net"
	"net/http"
	"os"
	"os/exec"
	"os/signal"
	"path/filepath"
	"strings"
	"syscall"
	"time"
)

func detectRuntimeBackend() string {
	if os.Getenv("TERMUX_VERSION") != "" || strings.Contains(os.Getenv("PREFIX"), "com.termux") {
		return "termux"
	}
	if _, err := os.Stat("/etc/debian_version"); err == nil {
		if _, vmErr := os.Stat("/dev/virtio-ports"); vmErr == nil {
			return "avf_linux"
		}
		if strings.Contains(strings.ToLower(os.Getenv("USER")), "droid") {
			return "avf_linux"
		}
		return "linux"
	}
	return "custom"
}

func tryAcquireWakeLock(backend string) bool {
	if backend != "termux" {
		return false
	}
	if path, err := exec.LookPath("termux-wake-lock"); err == nil {
		if err := exec.Command(path).Run(); err == nil {
			return true
		}
	}
	return false
}

func main() {
	var (
		port        int
		token       string
		workspace   string
		backend     string
		maxSessions int
		maxJobs     int
		allowBroad  bool
		showVersion bool
	)

	homeDir, _ := os.UserHomeDir()
	defaultWorkspace := filepath.Join(homeDir, "blorple_workspace")

	flag.IntVar(&port, "port", 8765, "Local loopback port to listen on (always bound to 127.0.0.1)")
	flag.StringVar(&token, "token", os.Getenv("BLORPLE_BRIDGE_TOKEN"), "256-bit Bearer authentication token")
	flag.StringVar(&workspace, "workspace", defaultWorkspace, "Root workspace directory for isolated sessions")
	flag.StringVar(&backend, "backend", "", "Runtime backend override (termux | avf_linux | linux | custom)")
	flag.IntVar(&maxSessions, "max-sessions", 8, "Maximum concurrent PTY sessions")
	flag.IntVar(&maxJobs, "max-jobs", 12, "Maximum concurrent background jobs")
	flag.BoolVar(&allowBroad, "allow-broad-storage", false, "Allow file tools outside the session workspace")
	flag.BoolVar(&showVersion, "version", false, "Print version and exit")
	flag.Parse()

	if showVersion {
		fmt.Printf("blorple-bridge %s\n", bridgeVersion)
		return
	}

	if strings.TrimSpace(token) == "" {
		token = "blrp_" + randomHex(32)
		log.Printf("[blorple-bridge] generated ephemeral token: %s", token)
	}

	if backend == "" {
		backend = detectRuntimeBackend()
	}

	absWorkspace, err := filepath.Abs(workspace)
	if err != nil {
		log.Fatalf("invalid workspace path: %v", err)
	}
	if err := os.MkdirAll(absWorkspace, 0o755); err != nil {
		log.Fatalf("cannot create workspace %s: %v", absWorkspace, err)
	}

	wakeLock := tryAcquireWakeLock(backend)
	bridge := NewBridgeServer(token, absWorkspace, backend, wakeLock, allowBroad, maxSessions, maxJobs)

	// Strictly bind to IPv4 loopback 127.0.0.1 — never 0.0.0.0.
	listenAddr := fmt.Sprintf("127.0.0.1:%d", port)
	listener, err := net.Listen("tcp4", listenAddr)
	if err != nil {
		log.Fatalf("failed to bind %s: %v", listenAddr, err)
	}

	httpServer := &http.Server{
		Handler:           bridge.Handler(),
		ReadHeaderTimeout: 10 * time.Second,
	}

	log.Printf("[blorple-bridge] v%s listening on http://%s (backend=%s, workspace=%s, wakeLock=%v)",
		bridgeVersion, listener.Addr().String(), backend, absWorkspace, wakeLock)

	sigCh := make(chan os.Signal, 1)
	signal.Notify(sigCh, os.Interrupt, syscall.SIGTERM)
	go func() {
		<-sigCh
		log.Println("[blorple-bridge] shutting down...")
		ctx, cancel := context.WithTimeout(context.Background(), 5*time.Second)
		defer cancel()
		_ = httpServer.Shutdown(ctx)
		bridge.Close()
	}()

	if err := httpServer.Serve(listener); err != nil && err != http.ErrServerClosed {
		log.Fatalf("server error: %v", err)
	}
}
