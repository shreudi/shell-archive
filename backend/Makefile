.PHONY: all build clean test fmt vet lint generate

BIN_DIR := bin
BINARY := $(BIN_DIR)/matus
GO := go

all: build

generate:
	@echo "Generating Wayland protocols..."
	$(GO) generate ./...

build:
	@mkdir -p $(BIN_DIR)
	$(GO) build -o $(BINARY) ./cmd/matus

fmt:
	$(GO) fmt ./...

vet:
	$(GO) vet ./...

lint: fmt vet
	@if command -v golangci-lint >/dev/null 2>&1; then \
		echo "Running golangci-lint..."; \
		golangci-lint run; \
	else \
		echo "golangci-lint not installed; go vet passed."; \
	fi

clean:
	rm -rf $(BIN_DIR)

test:
	$(GO) test -v ./...
