package screenshot

import (
	"bytes"
	"image"
	"image/png"
	"os"
	"path/filepath"
	"testing"
)

func TestCreateShmBuffer(t *testing.T) {
	buf, err := CreateShmBuffer(100, 100, 400)
	if err != nil {
		t.Fatalf("CreateShmBuffer failed: %v", err)
	}
	defer func() {
		_ = buf.Close()
	}()

	if buf.Width != 100 || buf.Height != 100 || buf.Stride != 400 {
		t.Errorf("Unexpected buffer dimensions: %dx%d (stride %d)", buf.Width, buf.Height, buf.Stride)
	}
	if len(buf.Data()) != 40000 {
		t.Errorf("Unexpected buffer data length: %d, expected 40000", len(buf.Data()))
	}
}

func TestCropAndEncodePNG(t *testing.T) {
	w, h := 100, 80
	stride := w * 4
	buf, err := CreateShmBuffer(w, h, stride)
	if err != nil {
		t.Fatalf("CreateShmBuffer failed: %v", err)
	}
	defer func() {
		_ = buf.Close()
	}()

	// Fill with synthetic ARGB (B=100, G=150, R=200, A=255)
	data := buf.Data()
	for i := 0; i < len(data); i += 4 {
		data[i+0] = 100 // B
		data[i+1] = 150 // G
		data[i+2] = 200 // R
		data[i+3] = 255 // A
	}

	crop := image.Rect(10, 10, 50, 40) // 40x30
	pngBytes, actualW, actualH, err := cropAndEncodePNG(buf, formatARGB8888, false, crop)
	if err != nil {
		t.Fatalf("cropAndEncodePNG failed: %v", err)
	}

	if actualW != 40 || actualH != 30 {
		t.Fatalf("Expected 40x30 crop, got %dx%d", actualW, actualH)
	}

	decoded, err := png.Decode(bytes.NewReader(pngBytes))
	if err != nil {
		t.Fatalf("Failed to decode encoded PNG: %v", err)
	}

	bounds := decoded.Bounds()
	if bounds.Dx() != 40 || bounds.Dy() != 30 {
		t.Errorf("Decoded PNG dimensions mismatch: %dx%d", bounds.Dx(), bounds.Dy())
	}

	r, g, b, a := decoded.At(0, 0).RGBA()
	// RGBA() returns 16-bit alpha-premultiplied values (0-65535)
	if r>>8 != 200 || g>>8 != 150 || b>>8 != 100 || a>>8 != 255 {
		t.Errorf("Decoded pixel color mismatch: R=%d G=%d B=%d A=%d", r>>8, g>>8, b>>8, a>>8)
	}
}

func TestSaveAndCopy(t *testing.T) {
	tmpDir, err := os.MkdirTemp("", "snip-test-*")
	if err != nil {
		t.Fatalf("Failed to create temp dir: %v", err)
	}
	defer func() {
		_ = os.RemoveAll(tmpDir)
	}()

	targetFile := filepath.Join(tmpDir, "sub", "crop.png")
	dummyPNG := []byte("fake-png-content")

	if err := saveAndCopy(dummyPNG, targetFile, false); err != nil {
		t.Fatalf("saveAndCopy failed: %v", err)
	}

	readBack, err := os.ReadFile(targetFile)
	if err != nil {
		t.Fatalf("Failed to read saved file: %v", err)
	}
	if !bytes.Equal(readBack, dummyPNG) {
		t.Errorf("Saved content does not match")
	}

	// Verify suppression flag was written
	suppressFile := filepath.Join(tmpDir, "sub", ".suppress_clipboard_notif")
	if _, err := os.Stat(suppressFile); err != nil {
		t.Errorf("Suppression flag not found: %v", err)
	}
}
