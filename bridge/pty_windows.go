//go:build windows

package main

import (
	"io"
	"os"
	"os/exec"
)

type windowsShell struct {
	cmd    *exec.Cmd
	stdin  io.WriteCloser
	stdout io.ReadCloser
	done   chan int
}

func startPTYProcess(cwd string, env []string, cols, rows int) (PTYProcess, error) {
	shell := "cmd.exe"
	args := []string{"/Q"}
	if sh, err := exec.LookPath("sh"); err == nil {
		shell = sh
		args = nil
	}
	cmd := exec.Command(shell, args...)
	cmd.Dir = cwd
	cmd.Env = append(os.Environ(), env...)
	stdin, err := cmd.StdinPipe()
	if err != nil {
		return nil, err
	}
	pr, pw := io.Pipe()
	cmd.Stdout = pw
	cmd.Stderr = pw
	if err := cmd.Start(); err != nil {
		_ = stdin.Close()
		_ = pr.Close()
		_ = pw.Close()
		return nil, err
	}

	done := make(chan int, 1)
	go func() {
		err := cmd.Wait()
		_ = pw.Close()
		if err == nil {
			done <- 0
		} else if exitErr, ok := err.(*exec.ExitError); ok {
			done <- exitErr.ExitCode()
		} else {
			done <- -1
		}
		close(done)
	}()

	return &windowsShell{
		cmd:    cmd,
		stdin:  stdin,
		stdout: pr,
		done:   done,
	}, nil
}

func (w *windowsShell) Read(b []byte) (int, error)  { return w.stdout.Read(b) }
func (w *windowsShell) Write(b []byte) (int, error) { return w.stdin.Write(b) }
func (w *windowsShell) Resize(cols, rows int) error { return nil }
func (w *windowsShell) Wait() (int, error) {
	code := <-w.done
	return code, nil
}
func (w *windowsShell) Close() error {
	_ = w.stdin.Close()
	if w.cmd.Process != nil {
		_ = w.cmd.Process.Kill()
	}
	return w.stdout.Close()
}

func configureExecProcessGroup(cmd *exec.Cmd) {}

func killProcessTree(cmd *exec.Cmd) {
	if cmd == nil || cmd.Process == nil {
		return
	}
	_ = cmd.Process.Kill()
}

func buildShellExecCmd(command, cwd string) *exec.Cmd {
	if sh, err := exec.LookPath("sh"); err == nil {
		cmd := exec.Command(sh, "-c", command)
		cmd.Dir = cwd
		return cmd
	}
	cmd := exec.Command("cmd.exe", "/C", command)
	cmd.Dir = cwd
	return cmd
}
