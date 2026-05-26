#!/bin/zsh
# Name: 01-scroll-current-message-to-top.sh
# Purpose: One-time helper to activate the currently open Messages conversation and scroll upward to encourage local iCloud Messages loading.
# Risk: LOW. UI automation only. Does not read, write, modify, or delete Messages data.
# Writes:
#   - reports/prep/current-thread-scroll-summary.txt
#   - reports/prep/current-thread-scroll-report.json
#   - reports/prep/logs/current-thread-scroll.log
#   - reports/prep/logs/progress_tool.log
# Deletes:
#   - tmp/current-thread-scroll/
# Network: none.
# Idempotency: SAFE TO RERUN.
# Usage:
#   ./scripts/01-scroll-current-message-to-top.sh
#   ./scripts/01-scroll-current-message-to-top.sh --scrolls 400
#   ./scripts/01-scroll-current-message-to-top.sh --pause 1
#   ./scripts/01-scroll-current-message-to-top.sh --load-pause 4
#   ./scripts/01-scroll-current-message-to-top.sh --no-progress-ui
# Self-deletes: no

setopt NO_UNSET
setopt PIPE_FAIL

SCRIPT_NAME="01-scroll-current-message-to-top"
SCRIPT_VERSION="1.0.0"
PROJECT_ROOT="/Users/allisongattone/Developer/one-time-imessage-extraction"

REPORT_DIR="$PROJECT_ROOT/reports/prep"
LOG_DIR="$REPORT_DIR/logs"
TMP_DIR="$PROJECT_ROOT/tmp/current-thread-scroll"

LOG_FILE="$LOG_DIR/current-thread-scroll.log"
PROGRESS_LOG="$LOG_DIR/progress_tool.log"
SUMMARY_FILE="$REPORT_DIR/current-thread-scroll-summary.txt"
REPORT_JSON="$REPORT_DIR/current-thread-scroll-report.json"
FAILURE_PROMPT="$REPORT_DIR/current-thread-scroll-failure-prompt.txt"

PROGRESS_TOOL="/Users/allisongattone/Developer/local-tools/onscreen_progress_bar"

MAX_SCROLLS=300
SCROLL_PAUSE_SECONDS=1
LOAD_PAUSE_SECONDS=3
USE_PROGRESS_UI="YES"

TOTAL_STEPS=6
CURRENT_STEP=0
WARNINGS=()
FAILED_CHECKS=()
RESULT="PASS"
STARTED_AT="$(date '+%Y-%m-%d %H:%M:%S')"

print_help() {
  cat <<HELP
Purpose:
  Activate Messages, make it full screen/maximized best-effort, and scroll upward in the currently open conversation.

Before running:
  1. Open Messages.
  2. Open the exact Troy/Shane conversation you want to load.
  3. Leave that conversation visible.
  4. Run this script.
  5. Do not use the Mac while it runs.

Usage:
  ./scripts/01-scroll-current-message-to-top.sh
  ./scripts/01-scroll-current-message-to-top.sh --scrolls 400
  ./scripts/01-scroll-current-message-to-top.sh --pause 1
  ./scripts/01-scroll-current-message-to-top.sh --load-pause 4
  ./scripts/01-scroll-current-message-to-top.sh --no-progress-ui

Flags:
  --scrolls N       Number of upward scroll attempts. Default: 300
  --pause N         Seconds between scroll attempts. Default: 1
  --load-pause N    Seconds to wait after opening Messages/fullscreen. Default: 3
  --no-progress-ui  Disable onscreen_progress_bar.
  --help            Show this help.

Risk:
  LOW. UI automation only. It does not modify Messages data.

Exit codes:
  0 success
  1 partial/warnings
  64 usage error
  65 missing dependency
  66 missing project/app
  70 automation failure
  130 interrupted
HELP
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --scrolls)
      [[ $# -ge 2 ]] || { echo "Missing value for --scrolls"; exit 64; }
      MAX_SCROLLS="$2"
      shift 2
      ;;
    --pause)
      [[ $# -ge 2 ]] || { echo "Missing value for --pause"; exit 64; }
      SCROLL_PAUSE_SECONDS="$2"
      shift 2
      ;;
    --load-pause)
      [[ $# -ge 2 ]] || { echo "Missing value for --load-pause"; exit 64; }
      LOAD_PAUSE_SECONDS="$2"
      shift 2
      ;;
    --no-progress-ui)
      USE_PROGRESS_UI="NO"
      shift
      ;;
    --help|-h)
      print_help
      exit 0
      ;;
    *)
      echo "Unknown flag: $1"
      echo "Run: ./scripts/01-scroll-current-message-to-top.sh --help"
      exit 64
      ;;
  esac
done

mkdir -p "$REPORT_DIR" "$LOG_DIR" "$TMP_DIR"

timestamp() {
  date '+%H:%M:%S'
}

log() {
  local message="$1"
  echo "[$(timestamp)] $message" | tee -a "$LOG_FILE"
}

progress_raw() {
  local payload="$1"

  if [[ "$USE_PROGRESS_UI" != "YES" ]]; then
    return 0
  fi

  if [[ ! -x "$PROGRESS_TOOL" ]]; then
    echo "[$(timestamp)] Progress tool unavailable: $PROGRESS_TOOL" >> "$PROGRESS_LOG"
    return 0
  fi

  "$PROGRESS_TOOL" "$payload" >> "$PROGRESS_LOG" 2>&1 || {
    echo "[$(timestamp)] Progress tool failed for payload: $payload" >> "$PROGRESS_LOG"
  }

  return 0
}

progress_step() {
  local stage="$1"
  local message="$2"

  CURRENT_STEP=$((CURRENT_STEP + 1))
  log "[$CURRENT_STEP/$TOTAL_STEPS] $stage — $message"
  progress_raw "$CURRENT_STEP|$TOTAL_STEPS|$stage|$message"
}

progress_preview() {
  local message="$1"
  log "$message"
  progress_raw "preview|$message"
}

cleanup_tmp() {
  if [[ -d "$TMP_DIR" ]]; then
    rm -rf -- "$TMP_DIR"
  fi
}

write_report() {
  local detail="$1"
  local ended_at
  ended_at="$(date '+%Y-%m-%d %H:%M:%S')"

  {
    echo "RESULT: $RESULT"
    echo "Phase: Current open Messages conversation local-load scroll"
    echo "Started: $STARTED_AT"
    echo "Ended: $ended_at"
    echo "Project root: $PROJECT_ROOT"
    echo
    echo "What this script did:"
    echo "- Activated Messages."
    echo "- Tried to make Messages full screen/maximized."
    echo "- Scrolled upward in the currently open conversation."
    echo "- Paused between scrolls to give iCloud Messages time to load older content."
    echo
    echo "Important limitation:"
    echo "This script cannot prove every iCloud message downloaded."
    echo "It only automates scrolling the currently open conversation upward."
    echo
    echo "Scroll settings:"
    echo "- Max scroll attempts: $MAX_SCROLLS"
    echo "- Pause between scrolls: $SCROLL_PAUSE_SECONDS second(s)"
    echo "- Initial load pause: $LOAD_PAUSE_SECONDS second(s)"
    echo
    echo "Warnings:"
    if (( ${#WARNINGS[@]} == 0 )); then
      echo "- none"
    else
      for warning in "${WARNINGS[@]}"; do
        echo "- $warning"
      done
    fi
    echo
    echo "Failed checks:"
    if (( ${#FAILED_CHECKS[@]} == 0 )); then
      echo "- none"
    else
      for failed in "${FAILED_CHECKS[@]}"; do
        echo "- $failed"
      done
    fi
    echo
    echo "Detail:"
    echo "$detail"
    echo
    echo "Next:"
    echo "Open the next Troy/Shane conversation manually, then rerun this same script."
    echo
    echo "After all relevant conversations have been scrolled to the top, run the extraction/export phase."
    echo
    echo "Log:"
    echo "$LOG_FILE"
    echo
    echo "Progress log:"
    echo "$PROGRESS_LOG"
  } > "$SUMMARY_FILE"

  /usr/bin/python3 - <<PY
import json
import pathlib

report = {
  "result": "$RESULT",
  "script": "$SCRIPT_NAME",
  "version": "$SCRIPT_VERSION",
  "started_at": "$STARTED_AT",
  "ended_at": "$ended_at",
  "project_root": "$PROJECT_ROOT",
  "max_scrolls": $MAX_SCROLLS,
  "scroll_pause_seconds": $SCROLL_PAUSE_SECONDS,
  "load_pause_seconds": $LOAD_PAUSE_SECONDS,
  "warnings": [
$(for warning in "${WARNINGS[@]}"; do /usr/bin/python3 -c 'import json,sys; print("    " + json.dumps(sys.argv[1]) + ",")' "$warning"; done)
  ],
  "failed_checks": [
$(for failed in "${FAILED_CHECKS[@]}"; do /usr/bin/python3 -c 'import json,sys; print("    " + json.dumps(sys.argv[1]) + ",")' "$failed"; done)
  ],
  "summary_file": "$SUMMARY_FILE",
  "log_file": "$LOG_FILE",
  "progress_log": "$PROGRESS_LOG",
  "limitation": "Best-effort UI automation only. Cannot prove every iCloud message downloaded."
}
pathlib.Path("$REPORT_JSON").write_text(json.dumps(report, indent=2), encoding="utf-8")
PY
}

fail() {
  local code="$1"
  local message="$2"

  RESULT="FAIL"
  FAILED_CHECKS+=("$message")

  cat > "$FAILURE_PROMPT" <<PROMPT
Act as a senior macOS zsh and AppleScript UI automation repair engineer.

Task:
Repair the current open Messages conversation scroll-prep script.

Failure:
$message

Project root:
$PROJECT_ROOT

Log:
$LOG_FILE

Progress log:
$PROGRESS_LOG

Requirements:
- Keep this as a one-time personal prep helper.
- The user manually opens the target Messages conversation before running.
- The script should activate Messages, make it full screen/maximized best-effort, and scroll upward.
- Do not read, modify, or delete Messages data.
- Do not claim it can prove all iCloud Messages downloaded.
- Use the local progress bar when available:
  /Users/allisongattone/Developer/local-tools/onscreen_progress_bar
- Clean temporary files after run.
- Output a corrected copy-paste-ready zsh script.

User corrections, additions, changes, or suggestions before proceeding:
PROMPT

  if command -v pbcopy >/dev/null 2>&1; then
    cat "$FAILURE_PROMPT" | pbcopy
  fi

  write_report "$message"
  cleanup_tmp
  progress_raw "done|Current conversation scroll failed."
  cat "$SUMMARY_FILE"
  exit "$code"
}

on_interrupt() {
  RESULT="PARTIAL"
  WARNINGS+=("Interrupted by user.")
  write_report "Interrupted by user."
  cleanup_tmp
  progress_raw "done|Interrupted."
  cat "$SUMMARY_FILE"
  exit 130
}

trap on_interrupt INT TERM
trap cleanup_tmp EXIT

progress_step "Preflight" "Checking project, commands, and Messages app."

if [[ ! -d "$PROJECT_ROOT" ]]; then
  fail 66 "Project root missing: $PROJECT_ROOT"
fi

for cmd in /usr/bin/osascript /usr/bin/python3 /usr/bin/open /bin/rm /bin/mkdir /usr/bin/tee; do
  if [[ ! -x "$cmd" ]]; then
    fail 65 "Missing required command: $cmd"
  fi
done

if [[ ! -d "/System/Applications/Messages.app" && ! -d "/Applications/Messages.app" ]]; then
  fail 66 "Messages.app not found."
fi

if [[ ! -x "$PROGRESS_TOOL" ]]; then
  WARNINGS+=("Progress tool not found/executable; continuing without onscreen progress.")
fi

progress_step "Activate Messages" "Bringing Messages to the front."

if ! /usr/bin/open -a Messages >> "$LOG_FILE" 2>&1; then
  fail 70 "Failed to open Messages."
fi

sleep "$LOAD_PAUSE_SECONDS"

progress_step "Fullscreen" "Making Messages full screen/maximized best-effort."

if ! /usr/bin/osascript <<'APPLESCRIPT' >> "$LOG_FILE" 2>&1
tell application "Messages" to activate
delay 1

tell application "System Events"
	tell process "Messages"
		set frontmost to true
		delay 1
		
		try
			set value of attribute "AXFullScreen" of window 1 to true
		on error
			try
				perform action "AXZoomWindow" of window 1
			on error
				try
					click button 2 of window 1
				end try
			end try
		end try
	end tell
end tell
APPLESCRIPT
then
  WARNINGS+=("Fullscreen/maximize automation had an issue. Continuing with scroll attempts.")
fi

sleep "$LOAD_PAUSE_SECONDS"

progress_step "Scroll" "Scrolling upward in the currently open conversation."

SCROLL_RESULT="$TMP_DIR/scroll_result.txt"

if ! /usr/bin/osascript "$MAX_SCROLLS" "$SCROLL_PAUSE_SECONDS" <<'APPLESCRIPT' > "$SCROLL_RESULT" 2>> "$LOG_FILE"
on run argv
	set maxScrolls to item 1 of argv as integer
	set pauseSeconds to item 2 of argv as real
	
	tell application "Messages" to activate
	delay 1
	
	tell application "System Events"
		tell process "Messages"
			set frontmost to true
			delay 1
			
			repeat with i from 1 to maxScrolls
				try
					key code 116 using {command down}
				on error
					try
						key code 116
					end try
				end try
				
				delay pauseSeconds
			end repeat
		end tell
	end tell
	
	return "Scroll attempts completed: " & maxScrolls
end run
APPLESCRIPT
then
  fail 70 "Scroll automation failed. Terminal may need Accessibility permission."
fi

SCROLL_TEXT="$(cat "$SCROLL_RESULT" 2>/dev/null || echo "Scroll completed.")"
progress_preview "$SCROLL_TEXT"

progress_step "Load pause" "Waiting after scroll attempts for any final local loading."

sleep "$LOAD_PAUSE_SECONDS"

progress_step "Report" "Writing summary and JSON report."

if (( ${#WARNINGS[@]} > 0 )); then
  RESULT="PARTIAL"
  DETAIL="Completed with warnings."
else
  RESULT="PASS"
  DETAIL="Completed successfully."
fi

write_report "$DETAIL"

progress_step "Cleanup" "Deleting temporary files."

cleanup_tmp

progress_raw "done|Current Messages conversation scroll complete."

cat "$SUMMARY_FILE"

/usr/bin/open "$REPORT_DIR" >/dev/null 2>&1 || true

exit 0
