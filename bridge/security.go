package main

import (
	"crypto/subtle"
	"errors"
	"net"
	"net/http"
	"os"
	"path/filepath"
	"strings"
)

var (
	ErrPathEscape   = errors.New("path escapes workspace boundary")
	ErrUnauthorized = errors.New("unauthorized")
)

// AuthMiddleware enforces Bearer authentication and strict loopback Host/Origin
// checks to prevent DNS rebinding and cross-origin attacks.
func (s *BridgeServer) AuthMiddleware(next http.Handler) http.Handler {
	return http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		if !isLoopbackHostHeader(r.Host) {
			http.Error(w, "forbidden host header", http.StatusForbidden)
			return
		}
		if origin := strings.TrimSpace(r.Header.Get("Origin")); origin != "" {
			if !isAllowedOrigin(origin) {
				http.Error(w, "forbidden origin", http.StatusForbidden)
				return
			}
		}

		token := extractBearerToken(r)
		if !constantTimeEqual(token, s.token) {
			w.Header().Set("WWW-Authenticate", `Bearer realm="blorple-bridge"`)
			http.Error(w, "unauthorized", http.StatusUnauthorized)
			return
		}

		next.ServeHTTP(w, r)
	})
}

func extractBearerToken(r *http.Request) string {
	auth := strings.TrimSpace(r.Header.Get("Authorization"))
	if len(auth) > 7 && strings.EqualFold(auth[:7], "Bearer ") {
		return strings.TrimSpace(auth[7:])
	}
	// WebSocket clients on some platforms pass token via query param.
	if strings.EqualFold(r.Header.Get("Upgrade"), "websocket") {
		return strings.TrimSpace(r.URL.Query().Get("token"))
	}
	return ""
}

func constantTimeEqual(a, b string) bool {
	if len(a) == 0 || len(b) == 0 || len(a) != len(b) {
		return false
	}
	return subtle.ConstantTimeCompare([]byte(a), []byte(b)) == 1
}

func isLoopbackHostHeader(hostHeader string) bool {
	h := strings.TrimSpace(hostHeader)
	if h == "" {
		return false
	}
	host := h
	if parsedHost, _, err := net.SplitHostPort(h); err == nil {
		host = parsedHost
	}
	return host == "127.0.0.1"
}

func isAllowedOrigin(origin string) bool {
	lower := strings.ToLower(strings.TrimSpace(origin))
	// Reject web browser origins completely unless strictly loopback IPv4.
	return strings.HasPrefix(lower, "http://127.0.0.1:") || lower == "http://127.0.0.1"
}

// ResolveSafePath canonicalizes relPath against workspaceRoot and blocks any
// parent traversal or symlink escape outside workspaceRoot unless allowBroad is true.
func ResolveSafePath(workspaceRoot, relPath string, allowBroad bool) (string, error) {
	if strings.TrimSpace(relPath) == "" {
		return "", errors.New("empty path")
	}
	if strings.ContainsRune(relPath, '\x00') {
		return "", errors.New("invalid null byte in path")
	}

	absRoot, err := filepath.Abs(workspaceRoot)
	if err != nil {
		return "", err
	}
	if err := os.MkdirAll(absRoot, 0o755); err != nil {
		return "", err
	}
	realRoot, err := filepath.EvalSymlinks(absRoot)
	if err != nil {
		realRoot = absRoot
	}

	var candidate string
	if filepath.IsAbs(relPath) {
		if !allowBroad {
			return "", ErrPathEscape
		}
		candidate = filepath.Clean(relPath)
	} else {
		candidate = filepath.Clean(filepath.Join(realRoot, relPath))
	}

	if allowBroad {
		return candidate, nil
	}

	// Verify lexical containment first.
	if !isWithinBase(realRoot, candidate) {
		return "", ErrPathEscape
	}

	// Verify symlink containment on the deepest existing ancestor (and target if it exists).
	if resolved, err := filepath.EvalSymlinks(candidate); err == nil {
		if !isWithinBase(realRoot, resolved) {
			return "", ErrPathEscape
		}
		return resolved, nil
	}

	// Target does not exist yet: walk up to deepest existing parent and verify symlinks.
	cur := filepath.Dir(candidate)
	for {
		if resolved, err := filepath.EvalSymlinks(cur); err == nil {
			if !isWithinBase(realRoot, resolved) {
				return "", ErrPathEscape
			}
			relFromCur, relErr := filepath.Rel(cur, candidate)
			if relErr != nil {
				return "", ErrPathEscape
			}
			finalPath := filepath.Clean(filepath.Join(resolved, relFromCur))
			if !isWithinBase(realRoot, finalPath) {
				return "", ErrPathEscape
			}
			return finalPath, nil
		}
		parent := filepath.Dir(cur)
		if parent == cur {
			break
		}
		cur = parent
	}

	return "", ErrPathEscape
}

func isWithinBase(base, target string) bool {
	rel, err := filepath.Rel(base, target)
	if err != nil {
		return false
	}
	if rel == "." {
		return true
	}
	if rel == ".." || strings.HasPrefix(rel, ".."+string(filepath.Separator)) {
		return false
	}
	return !filepath.IsAbs(rel)
}
