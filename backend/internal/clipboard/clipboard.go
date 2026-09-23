package clipboard

import (
	"bytes"
	"crypto/md5"
	"encoding/hex"
	"encoding/json"
	"fmt"
	"io"
	"net"
	"os"
	"os/exec"
	"path/filepath"
	"regexp"
	"sort"
	"strconv"
	"strings"
	"sync"
	"time"

	"matus/internal/logger"
	"matus/internal/server"
)

func getClipDir() string {
	if runtimeDir := os.Getenv("XDG_RUNTIME_DIR"); runtimeDir != "" {
		return filepath.Join(runtimeDir, "matushell", "clipboard-notif")
	}
	return filepath.Join(os.TempDir(), fmt.Sprintf("matushell-%d", os.Getuid()), "clipboard-notif")
}

func getClipImageDir() string {
	if runtimeDir := os.Getenv("XDG_RUNTIME_DIR"); runtimeDir != "" {
		return filepath.Join(runtimeDir, "matushell", "cliphist-image")
	}
	return filepath.Join(os.TempDir(), fmt.Sprintf("matushell-%d", os.Getuid()), "cliphist-image")
}

func getLockFile() string {
	if runtimeDir := os.Getenv("XDG_RUNTIME_DIR"); runtimeDir != "" {
		return filepath.Join(runtimeDir, "matushell", "snip", ".suppress_clipboard_notif")
	}
	return filepath.Join(os.TempDir(), fmt.Sprintf("matushell-%d", os.Getuid()), "snip", ".suppress_clipboard_notif")
}

func getLastHashFile() string {
	return filepath.Join(getClipDir(), ".last_hash")
}

const (
	maxClips = 10
)

var (
	dimRegex  = regexp.MustCompile(`(\d+)x(\d+)`)
	typeRegex = regexp.MustCompile(`(?i)\b(png|jpg|jpeg|gif|webp)\b`)
)

// Service supervises the Wayland clipboard image watcher and daemon clipboard handlers.
type Service struct {
	srv *server.Server
	cmd *exec.Cmd
	mu  sync.Mutex
}

// New creates and starts the clipboard watcher service and registers IPC handlers.
func New(srv *server.Server) *Service {
	s := &Service{
		srv: srv,
	}

	_ = os.MkdirAll(getClipDir(), 0700)
	_ = os.MkdirAll(getClipImageDir(), 0700)

	s.registerHandlers()

	if _, err := exec.LookPath("wl-paste"); err != nil {
		logger.Infof("Clipboard", "wl-paste not found in PATH, image watcher disabled")
		return s
	}

	s.seedInitialHash()
	s.startWatcher()

	return s
}

// Close stops the clipboard watcher child process.
func (s *Service) Close() {
	s.mu.Lock()
	defer s.mu.Unlock()

	if s.cmd != nil && s.cmd.Process != nil {
		_ = s.cmd.Process.Kill()
		s.cmd = nil
	}
}

func (s *Service) registerHandlers() {
	if s.srv == nil {
		return
	}

	s.srv.RegisterHandler("get_clipboard_history", func(client net.Conn, raw []byte) error {
		resp, err := GetHistory()
		if err != nil {
			logger.Warnf("Clipboard", "get_clipboard_history error: %v", err)
		}
		return s.srv.Reply(client, "clipboard_history", resp)
	})

	s.srv.RegisterHandler("copy_clipboard_entry", func(client net.Conn, raw []byte) error {
		var req CopyClipboardEntryRequest
		if err := json.Unmarshal(raw, &req); err != nil {
			return err
		}
		go func() {
			if err := CopyEntry(req.ID, req.IsImage, req.ImageType); err != nil {
				logger.Errorf("Clipboard", "Failed to copy entry %d: %v", req.ID, err)
			}
		}()
		return nil
	})

	s.srv.RegisterHandler("delete_clipboard_entry", func(client net.Conn, raw []byte) error {
		var req DeleteClipboardEntryRequest
		if err := json.Unmarshal(raw, &req); err != nil {
			return err
		}
		go func() {
			if err := DeleteEntry(req.ID); err != nil {
				logger.Errorf("Clipboard", "Failed to delete entry %d: %v", req.ID, err)
			}
		}()
		return nil
	})

	s.srv.RegisterHandler("wipe_clipboard", func(client net.Conn, raw []byte) error {
		go func() {
			if err := Wipe(); err != nil {
				logger.Errorf("Clipboard", "Failed to wipe clipboard: %v", err)
			}
		}()
		return nil
	})

	s.srv.RegisterHandler("decode_clipboard_image", func(client net.Conn, raw []byte) error {
		var req DecodeClipboardImageRequest
		if err := json.Unmarshal(raw, &req); err != nil {
			return err
		}
		go func() {
			ext, path, err := DecodeImage(req.ID, req.ImageType)
			if err != nil {
				logger.Warnf("Clipboard", "Failed to decode image entry %d: %v", req.ID, err)
				return
			}
			s.srv.Broadcast("clipboard_image_decoded", ImageDecodedResponse{
				ID:   req.ID,
				Ext:  ext,
				Path: path,
			})
		}()
		return nil
	})
}

// GetHistory queries cliphist list and returns parsed entries plus existing decoded image cache.
func GetHistory() (ClipboardHistoryResponse, error) {
	out, err := exec.Command("cliphist", "list").Output()
	if err != nil {
		return ClipboardHistoryResponse{
			Entries:       []ClipboardEntry{},
			DecodedImages: map[int]string{},
		}, err
	}

	entries := ParseCliphistList(out)
	decoded := scanDecodedImages(getClipImageDir())

	return ClipboardHistoryResponse{
		Entries:       entries,
		DecodedImages: decoded,
	}, nil
}

// ParseCliphistList parses raw output from cliphist list into typed ClipboardEntry slices.
func ParseCliphistList(output []byte) []ClipboardEntry {
	if len(output) == 0 {
		return []ClipboardEntry{}
	}

	lines := bytes.Split(output, []byte{'\n'})
	entries := make([]ClipboardEntry, 0, len(lines))

	for _, line := range lines {
		if len(line) == 0 {
			continue
		}

		tabIdx := bytes.IndexByte(line, '\t')
		if tabIdx == -1 {
			continue
		}

		id, err := strconv.Atoi(string(line[:tabIdx]))
		if err != nil {
			continue
		}

		content := string(line[tabIdx+1:])
		isImage := false
		imageType := ""
		dimensions := ""

		if strings.HasPrefix(content, "%%binary:") {
			isImage = true
			meta := strings.Split(content[9:], ":")
			if len(meta) >= 2 {
				dimensions = meta[0]
				imageType = meta[1]
			}
			if imageType == "" {
				imageType = "image/png"
			}
			content = ""
		} else if strings.HasPrefix(content, "[[") && strings.Contains(content, "binary data") {
			isImage = true
			if dimMatch := dimRegex.FindString(content); dimMatch != "" {
				dimensions = dimMatch
			}
			if typeMatch := typeRegex.FindString(content); typeMatch != "" {
				imageType = "image/" + strings.ToLower(typeMatch)
			} else {
				imageType = "image/png"
			}
			content = ""
		}

		entries = append(entries, ClipboardEntry{
			ID:         id,
			Content:    content,
			IsImage:    isImage,
			ImageType:  imageType,
			Dimensions: dimensions,
		})
	}

	return entries
}

// FindLineForID scans cliphist list output for the exact line beginning with `<id>\t`.
func FindLineForID(listOutput []byte, id int) []byte {
	prefix := []byte(strconv.Itoa(id) + "\t")
	lines := bytes.Split(listOutput, []byte{'\n'})
	for _, l := range lines {
		if bytes.HasPrefix(l, prefix) {
			return l
		}
	}
	return nil
}

// CopyEntry decodes a cliphist entry by ID and streams it directly to wl-copy.
func CopyEntry(id int, isImage bool, imageType string) error {
	decodeCmd := exec.Command("cliphist", "decode", strconv.Itoa(id))
	var copyCmd *exec.Cmd

	if isImage {
		mime := imageType
		if mime == "" {
			mime = "image/png"
		}
		copyCmd = exec.Command("wl-copy", "-t", mime)
	} else {
		copyCmd = exec.Command("wl-copy")
	}

	r, w := io.Pipe()
	decodeCmd.Stdout = w
	copyCmd.Stdin = r

	if err := decodeCmd.Start(); err != nil {
		_ = r.Close()
		_ = w.Close()
		return err
	}
	if err := copyCmd.Start(); err != nil {
		_ = r.Close()
		_ = w.Close()
		if decodeCmd.Process != nil {
			_ = decodeCmd.Process.Kill()
		}
		_ = decodeCmd.Wait()
		return err
	}

	defer func() {
		_ = r.Close()
		_ = w.Close()
		if decodeCmd.Process != nil {
			_ = decodeCmd.Process.Kill()
		}
	}()

	go func() {
		_ = decodeCmd.Wait()
		_ = w.Close()
	}()

	return copyCmd.Wait()
}

// DeleteEntry deletes an entry by ID from cliphist and deletes any cached thumbnail file.
func DeleteEntry(id int) error {
	listOut, err := exec.Command("cliphist", "list").Output()
	if err != nil {
		return err
	}

	line := FindLineForID(listOut, id)
	if len(line) == 0 {
		return fmt.Errorf("entry with id %d not found in cliphist list", id)
	}

	cmd := exec.Command("cliphist", "delete")
	cmd.Stdin = bytes.NewReader(line)
	if err := cmd.Run(); err != nil {
		return err
	}

	// Remove cached decoded image if any
	pattern := filepath.Join(getClipImageDir(), fmt.Sprintf("%d.*", id))
	if matches, err := filepath.Glob(pattern); err == nil {
		for _, m := range matches {
			_ = os.Remove(m)
		}
	}

	return nil
}

// Wipe clears all clipboard entries and wipes the image cache.
func Wipe() error {
	if err := exec.Command("cliphist", "wipe").Run(); err != nil {
		return err
	}

	if matches, err := filepath.Glob(filepath.Join(getClipImageDir(), "*")); err == nil {
		for _, m := range matches {
			_ = os.Remove(m)
		}
	}
	return nil
}

// DecodeImage decodes an image entry by ID to cliphist-image/<id>.<ext>.
func DecodeImage(id int, imageType string) (string, string, error) {
	clipImageDir := getClipImageDir()
	_ = os.MkdirAll(clipImageDir, 0700)
	ext := ExtForMime(imageType)
	dest := filepath.Join(clipImageDir, fmt.Sprintf("%d.%s", id, ext))

	if info, err := os.Stat(dest); err == nil && info.Size() > 0 {
		return ext, dest, nil
	}

	tmp := fmt.Sprintf("%s.tmp.%d.%d", dest, os.Getpid(), time.Now().UnixNano())
	cmd := exec.Command("cliphist", "decode", strconv.Itoa(id))
	out, err := cmd.Output()
	if err != nil || len(out) == 0 {
		return "", "", fmt.Errorf("failed to decode image entry %d: %w", id, err)
	}

	if err := os.WriteFile(tmp, out, 0644); err != nil {
		return "", "", err
	}

	if err := os.Rename(tmp, dest); err != nil {
		_ = os.Remove(tmp)
		return "", "", err
	}

	return ext, dest, nil
}

// ExtForMime maps an image MIME string to a clean file extension.
func ExtForMime(mime string) string {
	lower := strings.ToLower(mime)
	if strings.Contains(lower, "jpeg") || strings.Contains(lower, "jpg") {
		return "jpg"
	}
	if strings.Contains(lower, "webp") {
		return "webp"
	}
	if strings.Contains(lower, "gif") {
		return "gif"
	}
	return "png"
}

func scanDecodedImages(dir string) map[int]string {
	out := make(map[int]string)
	entries, err := os.ReadDir(dir)
	if err != nil {
		return out
	}
	for _, entry := range entries {
		if entry.IsDir() {
			continue
		}
		name := entry.Name()
		dotIdx := strings.LastIndexByte(name, '.')
		if dotIdx == -1 {
			continue
		}
		idStr := name[:dotIdx]
		ext := name[dotIdx+1:]
		if id, err := strconv.Atoi(idStr); err == nil {
			out[id] = ext
		}
	}
	return out
}

func (s *Service) seedInitialHash() {
	typesCmd := exec.Command("wl-paste", "-l")
	out, err := typesCmd.Output()
	if err != nil {
		return
	}

	hasImage := false
	for _, line := range strings.Split(string(out), "\n") {
		if strings.HasPrefix(strings.TrimSpace(line), "image/") {
			hasImage = true
			break
		}
	}

	if !hasImage {
		return
	}

	imgCmd := exec.Command("wl-paste", "--type", "image")
	imgBytes, err := imgCmd.Output()
	if err != nil || len(imgBytes) == 0 {
		return
	}

	h := md5.Sum(imgBytes)
	hashStr := hex.EncodeToString(h[:])
	_ = os.MkdirAll(getClipDir(), 0700)
	_ = os.WriteFile(getLastHashFile(), []byte(hashStr), 0600)
}

func (s *Service) startWatcher() {
	exe, err := os.Executable()
	if err != nil {
		exe = "matus"
	}

	cmd := exec.Command("wl-paste", "--type", "image", "--watch", exe, "clipnotify")
	if err := cmd.Start(); err != nil {
		logger.Errorf("Clipboard", "Failed to start wl-paste watcher: %v", err)
		return
	}

	s.mu.Lock()
	s.cmd = cmd
	s.mu.Unlock()

	logger.Infof("Clipboard", "Clipboard image watcher started (PID %d)", cmd.Process.Pid)

	go func() {
		_ = cmd.Wait()
		s.mu.Lock()
		if s.cmd == cmd {
			s.cmd = nil
		}
		s.mu.Unlock()
	}()
}

// HandleClipNotify processes image bytes piped via stdin from wl-paste --watch.
func HandleClipNotify() {
	if IsSuppressed(getLockFile(), 3*time.Second) {
		return
	}

	data, err := io.ReadAll(os.Stdin)
	if err != nil || len(data) == 0 {
		return
	}

	h := md5.Sum(data)
	hashStr := hex.EncodeToString(h[:])

	lastHashFile := getLastHashFile()
	if lastHash, err := os.ReadFile(lastHashFile); err == nil {
		if strings.TrimSpace(string(lastHash)) == hashStr {
			return
		}
	}

	clipDir := getClipDir()
	_ = os.MkdirAll(clipDir, 0700)
	_ = os.WriteFile(lastHashFile, []byte(hashStr), 0600)

	outPath := filepath.Join(clipDir, fmt.Sprintf("clip_%d.png", time.Now().UnixNano()))
	if err := os.WriteFile(outPath, data, 0600); err != nil {
		return
	}

	_ = exec.Command("notify-send", "-a", "Clipboard", "-i", "file://"+outPath,
		"-h", "string:image-path:file://"+outPath, "-t", "4000",
		"Image copied", "Image copied to clipboard").Run()

	PruneOldClips(clipDir, maxClips)
}

// IsSuppressed checks whether the lock file exists and was modified within threshold.
func IsSuppressed(path string, threshold time.Duration) bool {
	info, err := os.Stat(path)
	if err != nil {
		return false
	}
	return time.Since(info.ModTime()) < threshold
}

// PruneOldClips deletes all but the N most recent clip_*.png files in the target directory.
func PruneOldClips(dir string, keepCount int) {
	entries, err := os.ReadDir(dir)
	if err != nil {
		return
	}

	type fileWithTime struct {
		name    string
		modTime time.Time
	}

	var clips []fileWithTime
	for _, entry := range entries {
		if entry.IsDir() || !strings.HasPrefix(entry.Name(), "clip_") || !strings.HasSuffix(entry.Name(), ".png") {
			continue
		}
		info, err := entry.Info()
		if err != nil {
			continue
		}
		clips = append(clips, fileWithTime{name: entry.Name(), modTime: info.ModTime()})
	}

	if len(clips) <= keepCount {
		return
	}

	sort.Slice(clips, func(i, j int) bool {
		return clips[i].modTime.After(clips[j].modTime)
	})

	for _, old := range clips[keepCount:] {
		_ = os.Remove(filepath.Join(dir, old.name))
	}
}
