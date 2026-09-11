#!/usr/bin/env bash
# Used by: Services/MatusRecorderService.qml
#
# Backend helper for gpu-screen-recorder: handles starting recordings (region
# or monitor), clean SIGINT shutdown with atomic MOOV atom flush wait, pause toggling,
# and actionable notify-send completion dispatch (identical to ScreenSnip save).

set -euo pipefail

STAGE_DIR="/tmp/matushell-record"
STAGE_FILE="$STAGE_DIR/recording.mp4"
LOG_FILE="$STAGE_DIR/recorder.log"
PID_FILE="$STAGE_DIR/recorder.pid"
PAUSE_FILE="$STAGE_DIR/recording.paused"
SAVE_DIR="${RECORDINGS_DIR:-$HOME/Videos/Recordings}"

action="${1:-status}"
shift || true

# Only OUR recorder counts: the pid file scopes signaling and status to
# recordings this script started, so a user-launched gpu-screen-recorder is
# never hijacked or mistaken for a shell recording.
is_running() {
    [[ -f "$PID_FILE" ]] || return 1
    local pid
    pid="$(cat "$PID_FILE" 2>/dev/null)" || return 1
    [[ -n "$pid" ]] || return 1
    # comm is truncated to 15 chars by the kernel, hence the glob
    [[ "$(cat "/proc/$pid/comm" 2>/dev/null)" == gpu-screen-reco* ]]
}

recorder_pid() {
    cat "$PID_FILE" 2>/dev/null
}

start_recording() {
    if is_running; then
        echo "Recording already running" >&2
        exit 0
    fi

    local mode="fullscreen"
    local region=""
    local monitor=""
    local fps="60"
    local quality="very_high"
    local bitrate="0"
    local tune="quality"
    local audio="default_output"

    while [[ $# -gt 0 ]]; do
        case "$1" in
            --region)
                mode="region"
                region="$2"
                shift 2
                ;;
            --monitor)
                mode="monitor"
                monitor="$2"
                shift 2
                ;;
            --framerate|--fps)
                fps="$2"
                shift 2
                ;;
            --quality)
                quality="$2"
                shift 2
                ;;
            --bitrate)
                bitrate="$2"
                shift 2
                ;;
            --tune)
                tune="$2"
                shift 2
                ;;
            --audio)
                audio="$2"
                shift 2
                ;;
            *)
                shift
                ;;
        esac
    done

    mkdir -p "$STAGE_DIR"
    rm -f "$STAGE_FILE" "$PID_FILE" "$PAUSE_FILE"

    local -a cmd=("gpu-screen-recorder")

    if [[ "$mode" == "region" && -n "$region" ]]; then
        cmd+=("-w" "region" "-region" "$region")
    elif [[ -n "$monitor" ]]; then
        cmd+=("-w" "$monitor")
    else
        cmd+=("-w" "screen")
    fi

    cmd+=("-f" "$fps")

    # Custom bitrate: CBR mode is the only mode where -q takes kbps; otherwise -q is a preset name
    if ! [[ "$bitrate" =~ ^[0-9]+$ ]]; then
        bitrate=0
    fi
    if (( bitrate > 0 )); then
        cmd+=("-bm" "cbr" "-q" "$((bitrate * 1000))")
    else
        cmd+=("-q" "$quality")
    fi

    cmd+=("-tune" "$tune")

    if [[ -n "$audio" && "$audio" != "none" ]]; then
        cmd+=("-a" "$audio")
    fi

    cmd+=("-c" "mp4" "-o" "$STAGE_FILE")

    "${cmd[@]}" > "$LOG_FILE" 2>&1 &
    local pid=$!
    echo "$pid" > "$PID_FILE"

    # Give the process a moment to initialize or fail immediately
    sleep 0.4
    if ! kill -0 "$pid" >/dev/null 2>&1; then
        echo "gpu-screen-recorder failed to start:" >&2
        cat "$LOG_FILE" >&2 || true
        rm -f "$PID_FILE"
        exit 1
    fi

    # Only toast success once the encoder is verified alive — a failure here is
    # silent for the shell (detached), so the script owns the start notification
    notify-send -a 'ScreenRecorder' -t 4000 'Recording started' 'Recording...' || true
}

stop_recording() {
    if ! is_running; then
        rm -f "$PID_FILE"
        exit 0
    fi

    local pid
    pid="$(recorder_pid)"

    # gpu-screen-recorder saves cleanly on SIGINT
    kill -SIGINT "$pid" 2>/dev/null || true

    # Wait for process to flush video buffers and finalize mp4 container
    local elapsed=0
    local killed=0
    while is_running; do
        sleep 0.1
        elapsed=$((elapsed + 1))
        if [[ $elapsed -ge 100 ]]; then
            # 10 second timeout safety net — hard kill means no moov flush,
            # so the staged file is corrupt and must not be published
            kill -SIGKILL "$pid" 2>/dev/null || true
            killed=1
            break
        fi
    done

    rm -f "$PID_FILE" "$PAUSE_FILE"

    if [[ $killed -eq 1 ]]; then
        rm -f "$STAGE_FILE"
        notify-send -a 'ScreenRecorder' 'Recording failed' 'Encoder did not exit cleanly, recording was discarded' || true
        return
    fi

    # Move staged recording to user recordings directory
    if [[ -f "$STAGE_FILE" ]]; then
        mkdir -p "$SAVE_DIR"
        local file_name="recording_$(date +'%Y-%m-%d_%H.%M.%S').mp4"
        local saved_path="$SAVE_DIR/$file_name"
        mv -f "$STAGE_FILE" "$saved_path"

        # Actionable toast: View opens video playback, Folder opens destination directory
        local choice
        choice=$(notify-send -a 'ScreenRecorder' \
            -A 'view=View' \
            -A 'folder=Folder' \
            -t 6000 \
            'Recording saved' \
            "$file_name") || true

        case "$choice" in
            view)
                xdg-open "$saved_path" >/dev/null 2>&1 &
                ;;
            folder)
                xdg-open "$SAVE_DIR" >/dev/null 2>&1 &
                ;;
        esac
    fi
}

pause_recording() {
    is_running || return 0
    local pid
    pid="$(recorder_pid)"
    # SIGUSR2 toggles pause in gpu-screen-recorder; the flag file mirrors the
    # toggled state so `status` (and the shell's poll) can converge on it
    if kill -SIGUSR2 "$pid" 2>/dev/null; then
        if [[ -f "$PAUSE_FILE" ]]; then
            rm -f "$PAUSE_FILE"
        else
            touch "$PAUSE_FILE"
        fi
    fi
}

status_recording() {
    if is_running; then
        if [[ -f "$PAUSE_FILE" ]]; then
            echo "paused"
        else
            echo "recording"
        fi
        exit 0
    else
        echo "stopped"
        exit 1
    fi
}

case "$action" in
    start)
        start_recording "$@"
        ;;
    stop)
        stop_recording
        ;;
    pause)
        pause_recording
        ;;
    status)
        status_recording
        ;;
    *)
        echo "Usage: $0 {start|stop|pause|status} [options]" >&2
        exit 1
        ;;
esac
