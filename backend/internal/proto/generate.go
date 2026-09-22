package proto

// Generate Wayland wire protocol bindings from XML specifications:
//
//go:generate go run github.com/AvengeMedia/dankgo/cmd/go-wayland-scanner -i xml/wlr-screencopy-unstable-v1.xml -o wlr_screencopy/screencopy.go -pkg wlr_screencopy
//go:generate go run github.com/AvengeMedia/dankgo/cmd/go-wayland-scanner -i xml/wlr-gamma-control-unstable-v1.xml -o wlr_gamma_control/gamma_control.go -pkg wlr_gamma_control
