package screenshot

import (
	"fmt"
	"os"

	"golang.org/x/sys/unix"
)

// ShmBuffer manages a POSIX shared memory buffer mapped into process memory.
type ShmBuffer struct {
	fd     int
	data   []byte
	size   int
	Width  int
	Height int
	Stride int
	Format uint32
}

// CreateShmBuffer allocates a new shared memory buffer of the requested dimensions.
func CreateShmBuffer(width, height, stride int) (*ShmBuffer, error) {
	size := stride * height
	if size <= 0 {
		return nil, fmt.Errorf("invalid shm buffer size: %dx%d (stride %d)", width, height, stride)
	}

	fd, err := unix.MemfdCreate("matus-shm", 0)
	if err != nil {
		// Fallback to anonymous temporary file
		f, fErr := os.CreateTemp("", "matus-shm-*")
		if fErr != nil {
			return nil, fmt.Errorf("memfd_create (%v) and temp file fallback failed: %w", err, fErr)
		}
		fd = int(f.Fd())
		_ = os.Remove(f.Name())
	}

	if err := unix.Ftruncate(fd, int64(size)); err != nil {
		_ = unix.Close(fd)
		return nil, fmt.Errorf("ftruncate shm buffer: %w", err)
	}

	data, err := unix.Mmap(fd, 0, size, unix.PROT_READ|unix.PROT_WRITE, unix.MAP_SHARED)
	if err != nil {
		_ = unix.Close(fd)
		return nil, fmt.Errorf("mmap shm buffer: %w", err)
	}

	return &ShmBuffer{
		fd:     fd,
		data:   data,
		size:   size,
		Width:  width,
		Height: height,
		Stride: stride,
	}, nil
}

// Fd returns the underlying file descriptor for wl_shm_pool creation.
func (b *ShmBuffer) Fd() int {
	return b.fd
}

// Size returns total allocated buffer size in bytes.
func (b *ShmBuffer) Size() int {
	return b.size
}

// Data returns the raw mapped byte slice.
func (b *ShmBuffer) Data() []byte {
	return b.data
}

// Close unmaps memory and closes the file descriptor.
func (b *ShmBuffer) Close() error {
	var firstErr error
	if b.data != nil {
		if err := unix.Munmap(b.data); err != nil {
			firstErr = err
		}
		b.data = nil
	}
	if b.fd >= 0 {
		if err := unix.Close(b.fd); err != nil && firstErr == nil {
			firstErr = err
		}
		b.fd = -1
	}
	return firstErr
}
