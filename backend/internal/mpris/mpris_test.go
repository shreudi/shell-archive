package mpris

import (
	"encoding/json"
	"testing"
)

func TestPositionReplyShape(t *testing.T) {
	tests := []struct {
		name     string
		reply    positionReply
		position float64
		found    bool
		serial   uint64
		json     string
	}{
		{
			name:     "found reply carries seconds and serial",
			reply:    positionReply{Position: 12.345678, Found: true, Serial: 9},
			position: 12.345678,
			found:    true,
			serial:   9,
			json:     `{"position":12.345678,"found":true,"serial":9}`,
		},
		{
			name:     "miss reply found false",
			reply:    positionReply{Serial: 3},
			position: 0,
			found:    false,
			serial:   3,
			json:     `{"position":0,"found":false,"serial":3}`,
		},
	}

	for _, tc := range tests {
		t.Run(tc.name, func(t *testing.T) {
			if tc.reply.Position != tc.position || tc.reply.Found != tc.found || tc.reply.Serial != tc.serial {
				t.Fatalf("reply fields mismatch: %+v", tc.reply)
			}
			data, err := json.Marshal(tc.reply)
			if err != nil {
				t.Fatalf("marshal: %v", err)
			}
			if string(data) != tc.json {
				t.Fatalf("json shape mismatch:\n got %s\nwant %s", data, tc.json)
			}
		})
	}
}

func TestPositionRequestUnmarshal(t *testing.T) {
	var req positionRequest
	payload := `{"busName":":1.42","serial":5}`
	if err := json.Unmarshal([]byte(payload), &req); err != nil {
		t.Fatalf("unmarshal: %v", err)
	}
	if req.BusName != ":1.42" || req.Serial != 5 {
		t.Fatalf("request fields mismatch: %+v", req)
	}
}
