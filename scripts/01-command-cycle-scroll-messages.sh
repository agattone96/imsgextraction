#!/bin/zsh
# Name: 01-command-cycle-scroll-messages.sh
# Purpose: Cycle through already-open Messages windows and scroll each upward to encourage local iCloud Messages loading.
# Risk: LOW. UI automation only. Does not read, copy, modify, or delete Messages data.
# Writes:
#   - reports/prep/command-cycle-scroll-summary.txt
#   - reports/prep/command-cycle-scroll-report.json
#   - reports/prep/logs/command-cycle-scroll.log
#   - reports/prep/logs/progress_tool.log
# Deletes:
#   - tmp/command-cycle-scroll/
# Network: none.
# Idempotency: SAFE TO RERUN.
# Usage:
#   ./scripts/01-command-cycle-scroll-messages.sh
#   ./scripts/01-command-cycle-scroll-messages.sh --windows 4 --batches 80
# Self-deletes: no

setopt NO_UNSET
setopt PIPE_FAIL

SCRIPT_NAME="01-command-cycle-scroll-messages"
SCRIPT_VERSION="1.0.0"
PROJECT_ROOT="/Users/allisongattone/Developer/one-time-imessage-extraction"
PROGRESS_TOOL="/Users/allisongattone/Developer/local-tools/onscreen_progress_bar"

REPORT_DIR="$PROJECT_ROOT/reports/prep"
LOG_DIR="$REPORT_DIR/logs"
TMP_DIR="$PROJECT_ROOT/tmp/command-cycle-scroll"

LOG_FILE="$LOG_DIR/command-cycle-scroll.log"
PROGRESS_LOG="$LOG_DIR/progress_tool.log"
SUMMARY_FILE="$REPORT_DIR/command-cycle-scroll-summary.txt"
REPORT_JSON="$REPORT_DIR/command-cycle-scroll-report.json"
FAILURE_PROMPT="$REPORT_DIR/command-cycle-scroll-failure-prompt.txt"

WINDOWS_TO_CYCLE=4
BATCHES_PER_WINDOW=60
SCROLLS_PER_BATCH=8
PAUSE_BETWEEN_BATCHES=1
LONG_PAUSE_EVERY=10
LONG_PAUSE_SECONDS=6
USE_PROGRESS_UI="YES"

mkdir -p "$REPORT_DIR" "$LOG_DIR" "$TMP_DIR"
: > "$LOG_FILE"
: > "$PROGRESS_LOG"

WARNINGS_FILE="$TMP_DIR/warnings.txt"
FAILED_FILE="$TMP_DIR/failed.txt"
PROGRESS_OK_FILE="$TMP_DIR/progress_ok.txt"
: > "$WARNINGS_FILE"
: > "$FAILED_FILE"
: > "$PROGRESS_OK_FILE"

STARTED_AT="$(date '+%Y-%m-%d %H:%M:%S')"

print_help() {
  cat <<HELP
Purpose:
  Cycle through already-open Messages windows and scroll each upward.

Before running:
  1. Open Messages.
  2. Open all Troy/Shane windows you want loaded.
  3. Leave Messages visible.
  4. Do not use the Mac while this runs.

Usage:
  ./scripts/01-command-cycle-scroll-messages.sh
  ./scripts/01-command-cycle-scroll-messages.sh --windows 4 --batches 80
  ./scripts/01-command-cycle-scroll-messages.sh --no-progress-ui

Flags:
  --windows N       Number of Messages windows to cycle through. Default: 4
  --batches N       Scroll batches per window. Default: 60
  --per-batch N     Scroll keystrokes per batch. Default: 8
  --pause N         Pause between batches in seconds. Default: 1
  --long-pause N    Long loading pause every 10 batches. Default: 6
  --no-progress-ui  Disable progress bar calls.
  --help            Show this help.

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
    --windows)
      WINDOWS_TO_CYCLE="$2"
      shift 2
      ;;
    --batches)
      BATCHES_PER_WINDOW="$2"
      shift 2
      ;;
    --per-batch)
      SCROLLS_PER_BATCH="$2"
      shift 2
      ;;
    --pause)
      PAUSE_BETWEEN_BATCHES="$2"
      shift 2
      ;;
    --long-pause)
      LONG_PAUSE_SECONDS="$2"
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
      echo "Run: ./scripts/01-command-cycle-scroll-messages.sh --help"
      exit 64
      ;;
  esac
done

timestamp() {
  date '+%H:%M:%S'
}

log() {
  echo "[$(timestamp)] $1" >> "$LOG_FILE"
}

say_terminal() {
  echo "[$(timestamp)] $1"
  log "$1"
}

warn() {
  echo "$1" >> "$WARNINGS_FILE"
  log "WARNING: $1"
}

fail_record() {
  echo "$1" >> "$FAILED_FILE"
  log "FAILED: $1"
}

cleanup_tmp() {
  rm -rf -- "$TMP_DIR" 2>/dev/null || true
}

progress_raw() {
  local payload="$1"

  [[ "$USE_PROGRESS_UI" == "YES" ]] || return 0

  if [[ ! -e "$PROGRESS_TOOL" ]]; then
    echo "[$(timestamp)] Missing progress tool: $PROGRESS_TOOL" >> "$PROGRESS_LOG"
    return 0
  fi

  # Try direct executable call first.
  if [[ -x "$PROGRESS_TOOL" && ! -d "$PROGRESS_TOOL" ]]; then
    "$PROGRESS_TOOL" "$payload" >> "$PROGRESS_LOG" 2>&1
    local code=$?
    if [[ $code -eq 0 ]]; then
      echo "OK" > "$PROGRESS_OK_FILE"
      return 0
    fi
    echo "[$(timestamp)] Direct progress call failed with $code: $payload" >> "$PROGRESS_LOG"
  fi

  # Try app bundle open if this is an app-style tool.
  if [[ -d "$PROGRESS_TOOL" ]]; then
    /usr/bin/open "$PROGRESS_TOOL" --args "$payload" >> "$PROGRESS_LOG" 2>&1
    local code=$?
    if [[ $code -eq 0 ]]; then
      echo "OK" > "$PROGRESS_OK_FILE"
      return 0
    fi
    echo "[$(timestamp)] open --args progress call failed with $code: $payload" >> "$PROGRESS_LOG"
  fi

  return 0
}

progress_step() {
  local current="$1"
  local total="$2"
  local stage="$3"
  local message="$4"

  say_terminal "[$current/$total] $stage — $message"
  progress_raw "$current|$total|$stage|$message"
}

progress_preview() {
  log "$1"
  progress_raw "preview|$1"
}

write_report() {
  local result="$1"
  local detail="$2"
  local ended_at
  ended_at="$(date '+%Y-%m-%d %H:%M:%S')"

  local progress_status="not_confirmed"
  [[ -s "$PROGRESS_OK_FILE" ]] && progress_status="called_successfully"

  {
    echo "RESULT: $result"
    echo "Script: $SCRIPT_NAME $SCRIPT_VERSION"
    echo "Started: $STARTED_AT"
    echo "Ended: $ended_at"
    echo
    echo "What this did:"
    echo "- Activated Messages."
    echo "- Used already-open Messages windows."
    echo "- Cycled windows using Command + backtick."
    echo "- Scrolled upward using Command + Up, Page Up, and Home keystrokes."
    echo "- Used progress bar when callable."
    echo "- Did not read, copy, modify, or delete Messages data."
    echo
    echo "Settings:"
    echo "- Windows to cycle: $WINDOWS_TO_CYCLE"
    echo "- Batches per window: $BATCHES_PER_WINDOW"
    echo "- Scrolls per batch: $SCROLLS_PER_BATCH"
    echo "- Pause between batches: $PAUSE_BETWEEN_BATCHES"
    echo "- Long pause every $LONG_PAUSE_EVERY batches: $LONG_PAUSE_SECONDS"
    echo
    echo "Progress bar status:"
    echo "$progress_status"
    echo
    echo "Warnings:"
    if [[ -s "$WARNINGS_FILE" ]]; then
      sed 's/^/- /' "$WARNINGS_FILE"
    else
      echo "- none"
    fi
    echo
    echo "Failed checks:"
    if [[ -s "$FAILED_FILE" ]]; then
      sed 's/^/- /' "$FAILED_FILE"
    else
      echo "- none"
    fi
    echo
    echo "Detail:"
    echo "$detail"
    echo
    echo "Next:"
    echo "If the visible Messages windows changed/loaded upward, rerun with more batches if needed:"
    echo "./scripts/01-command-cycle-scroll-messages.sh --windows $WINDOWS_TO_CYCLE --batches 100"
    echo
    echo "If the progress bar still did not appear, upload this zip:"
    echo "cd /Users/allisongattone/Developer/local-tools && zip -r ~/Desktop/onscreen_progress_bar.zip onscreen_progress_bar"
    echo
    echo "Log:"
    echo "$LOG_FILE"
    echo
    echo "Progress log:"
    echo "$PROGRESS_LOG"
  } > "$SUMMARY_FILE"

  REPORT_JSON="$REPORT_JSON" \
  RESULT="$result" \
  SCRIPT_NAME="$SCRIPT_NAME" \
  SCRIPT_VERSION="$SCRIPT_VERSION" \
  STARTED_AT="$STARTED_AT" \
  ENDED_AT="$ended_at" \
  WINDOWS_TO_CYCLE="$WINDOWS_TO_CYCLE" \
  BATCHES_PER_WINDOW="$BATCHES_PER_WINDOW" \
  SCROLLS_PER_BATCH="$SCROLLS_PER_BATCH" \
  PAUSE_BETWEEN_BATCHES="$PAUSE_BETWEEN_BATCHES" \
  LONG_PAUSE_SECONDS="$LONG_PAUSE_SECONDS" \
  PROGRESS_STATUS="$progress_status" \
  DETAIL="$detail" \
  SUMMARY_FILE="$SUMMARY_FILE" \
  LOG_FILE="$LOG_FILE" \
  PROGRESS_LOG="$PROGRESS_LOG" \
  WARNINGS_FILE="$WARNINGS_FILE" \
  FAILED_FILE="$FAILED_FILE" \
  /usr/bin/python3 <<'PY'
import json
import os
import pathlib

def read_lines(path):
    p = pathlib.Path(path)
    if not p.exists():
        return []
    return [x.strip() for x in p.read_text(encoding="utf-8", errors="replace").splitlines() if x.strip()]

report = {
    "result": os.environ["RESULT"],
    "script": os.environ["SCRIPT_NAME"],
    "version": os.environ["SCRIPT_VERSION"],
    "started_at": os.environ["STARTED_AT"],
    "ended_at": os.environ["ENDED_AT"],
    "settings": {
        "windows_to_cycle": int(os.environ["WINDOWS_TO_CYCLE"]),
        "batches_per_window": int(os.environ["BATCHES_PER_WINDOW"]),
        "scrolls_per_batch": int(os.environ["SCROLLS_PER_BATCH"]),
        "pause_between_batches": float(os.environ["PAUSE_BETWEEN_BATCHES"]),
        "long_pause_seconds": float(os.environ["LONG_PAUSE_SECONDS"]),
    },
    "progress_status": os.environ["PROGRESS_STATUS"],
    "warnings": read_lines(os.environ["WARNINGS_FILE"]),
    "failed_checks": read_lines(os.environ["FAILED_FILE"]),
    "detail": os.environ["DETAIL"],
    "summary_file": os.environ["SUMMARY_FILE"],
    "log_file": os.environ["LOG_FILE"],
    "progress_log": os.environ["PROGRESS_LOG"],
}
pathlib.Path(os.environ["REPORT_JSON"]).write_text(json.dumps(report, indent=2), encoding="utf-8")
PY
}

fail() {
  local code="$1"
  local message="$2"

  fail_record "$message"

  cat > "$FAILURE_PROMPT" <<PROMPT
Act as a senior macOS zsh and AppleScript UI automation repair engineer.

Task:
Repair the command-cycle Messages scroll script.

Failure:
$message

Project root:
$PROJECT_ROOT

Log:
$LOG_FILE

Progress log:
$PROGRESS_LOG

Requirements:
- Use already-open Messages windows.
- Cycle windows using Command + backtick.
- Scroll upward using keyboard events.
- Use the local progress bar:
  /Users/allisongattone/Developer/local-tools/onscreen_progress_bar
- Do not read, copy, modify, or delete Messages data.
- Keep temporary cleanup.
- Output one corrected copy-paste-ready zsh script.

User corrections, additions, changes, or suggestions before proceeding:
PROMPT

  pbcopy < "$FAILURE_PROMPT" 2>/dev/null || true

  write_report "FAIL" "$message"
  progress_raw "done|Command-cycle scroll failed"
  cat "$SUMMARY_FILE"
  cleanup_tmp
  exit "$code"
}

interrupt() {
  warn "Interrupted by user."
  write_report "PARTIAL" "Interrupted by user."
  progress_raw "done|Interrupted"
  cat "$SUMMARY_FILE"
  cleanup_tmp
  exit 130
}

trap interrupt INT TERM

progress_step 1 5 "Preflight" "Checking project, Messages, permissions, and progress bar."

[[ -d "$PROJECT_ROOT" ]] || fail 66 "Missing project root: $PROJECT_ROOT"

for cmd in /usr/bin/osascript /usr/bin/open /usr/bin/python3 /usr/bin/sed /usr/bin/head /bin/rm /bin/mkdir; do
  [[ -x "$cmd" ]] || fail 65 "Missing required command: $cmd"
done

if [[ ! -d "/System/Applications/Messages.app" && ! -d "/Applications/Messages.app" ]]; then
  fail 66 "Messages.app not found."
fi

if [[ ! -e "$PROGRESS_TOOL" ]]; then
  warn "Progress tool path does not exist: $PROGRESS_TOOL"
else
  progress_raw "preview|Progress bar test: command-cycle Messages scroll"
fi

progress_step 2 5 "Accessibility" "Testing Terminal control of System Events."

if ! /usr/bin/osascript <<'APPLESCRIPT' >> "$LOG_FILE" 2>&1
tell application "System Events"
	return name of first process
end tell
APPLESCRIPT
then
  /usr/bin/open "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility" >/dev/null 2>&1 || true
  fail 70 "Terminal needs Accessibility permission. Enable Terminal under Privacy & Security → Accessibility, then rerun."
fi

progress_step 3 5 "Activate Messages" "Bringing Messages to front."

/usr/bin/open -a Messages >> "$LOG_FILE" 2>&1 || fail 70 "Could not open Messages."
sleep 1

progress_step 4 5 "Cycle and scroll" "Cycling open Messages windows and scrolling upward."

if ! /usr/bin/osascript - "$WINDOWS_TO_CYCLE" "$BATCHES_PER_WINDOW" "$SCROLLS_PER_BATCH" "$PAUSE_BETWEEN_BATCHES" "$LONG_PAUSE_EVERY" "$LONG_PAUSE_SECONDS" <<'APPLESCRIPT' >> "$LOG_FILE" 2>&1
on run argv
	set windowsToCycle to item 1 of argv as integer
	set batchesPerWindow to item 2 of argv as integer
	set scrollsPerBatch to item 3 of argv as integer
	set pauseBetweenBatches to item 4 of argv as real
	set longPauseEvery to item 5 of argv as integer
	set longPauseSeconds to item 6 of argv as real
	
	tell application "Messages" to activate
	delay 1
	
	tell application "System Events"
		tell process "Messages"
			set frontmost to true
			delay 1
			
			repeat with w from 1 to windowsToCycle
				-- Cycle to next open Messages window. macOS window switch is Command + backtick.
				if w > 1 then
					key code 50 using {command down}
					delay 1
				end if
				
				repeat with b from 1 to batchesPerWindow
					repeat with s from 1 to scrollsPerBatch
						-- Try several upward navigation keys because Messages focus is rude.
						try
							key code 126 using {command down} -- Command + Up
						end try
						delay 0.05
						try
							key code 116 -- Page Up
						end try
						delay 0.05
						try
							key code 115 -- Home
						end try
						delay 0.05
					end repeat
					
					delay pauseBetweenBatches
					
					if b mod longPauseEvery = 0 then
						delay longPauseSeconds
					end if
				end repeat
			end repeat
		end tell
	end tell
end run
APPLESCRIPT
then
  fail 70 "Command-cycle scroll automation failed."
fi

progress_preview "Command-cycle scroll completed."

progress_step 5 5 "Report" "Writing summary and cleaning temporary files."

if [[ ! -s "$PROGRESS_OK_FILE" && "$USE_PROGRESS_UI" == "YES" ]]; then
  warn "Progress bar call was not confirmed. Upload the tool zip if you want me to inspect its expected API."
fi

if [[ -s "$FAILED_FILE" ]]; then
  write_report "FAIL" "Completed with failed checks."
  progress_raw "done|Command-cycle scroll failed"
  cat "$SUMMARY_FILE"
  cleanup_tmp
  exit 1
elif [[ -s "$WARNINGS_FILE" ]]; then
  write_report "PARTIAL" "Completed with warnings."
  progress_raw "done|Command-cycle scroll completed with warnings"
  cat "$SUMMARY_FILE"
  cleanup_tmp
  open "$REPORT_DIR" >/dev/null 2>&1 || true
  exit 1
else
  write_report "PASS" "Completed successfully."
  progress_raw "done|Command-cycle scroll completed"
  cat "$SUMMARY_FILE"
  cleanup_tmp
  open "$REPORT_DIR" >/dev/null 2>&1 || true
  exit 0
fi
