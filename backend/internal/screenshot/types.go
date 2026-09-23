package screenshot

// SnipRegionRequest represents a region screenshot request from Quickshell.
type SnipRegionRequest struct {
	Monitor string `json:"monitor"`
	X       int    `json:"x"`
	Y       int    `json:"y"`
	Width   int    `json:"width"`
	Height  int    `json:"height"`
	Copy    bool   `json:"copy"`
	Save    bool   `json:"save"`
	Path    string `json:"path"`
}

// SnipFullscreenRequest represents a fullscreen screenshot request from Quickshell.
type SnipFullscreenRequest struct {
	Monitor string `json:"monitor"`
	Copy    bool   `json:"copy"`
	Save    bool   `json:"save"`
	Path    string `json:"path"`
}

// SnipDoneData represents the response payload emitted when a snip succeeds.
type SnipDoneData struct {
	Path   string `json:"path"`
	Width  int    `json:"width"`
	Height int    `json:"height"`
	Copied bool   `json:"copied"`
	Saved  bool   `json:"saved"`
}

// PickColorRequest represents a color sampling request from Quickshell.
type PickColorRequest struct {
	Monitor string `json:"monitor"`
	X       int    `json:"x"`
	Y       int    `json:"y"`
	Copy    bool   `json:"copy"`
}

// ColorPickedData represents the response payload emitted when a color is sampled.
type ColorPickedData struct {
	Hex      string `json:"hex"`
	HexUpper string `json:"hexUpper"`
	R        uint8  `json:"r"`
	G        uint8  `json:"g"`
	B        uint8  `json:"b"`
	Copied   bool   `json:"copied"`
}
