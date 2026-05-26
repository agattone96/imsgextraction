#!/bin/zsh
# Name: 01-progress-piped-command-tab-scroll.sh
# Purpose: Use the real stdin-driven onscreen_progress_bar while cycling back to Messages with Command+Tab and scrolling open Messages windows upward.
# Risk: LOW. UI automation only. Does not read, copy, modify, or delete Messages data.
# Writes:
#   - reports/prep/progress-piped-command-tab-summary.txt
#   - reports/prep/progress-piped-command-tab-report.json
#   - reports/prep/logs/progress-piped-command-tab.log
# Deletes:
#   - tmp/progress-piped-command-tab/
# Network: none.
# Idempotency: SAFE TO RERUN.
# Usage:
#   ./scripts/01-progress-piped-command-tab-scroll.sh
#   ./scripts/01-progress-piped-command-tab-scroll.sh --windows 4 --batches 60
# Self-deletes: no

setopt NO_UNSET
setopt PIPE_FAIL

SCRIPT_NAME="01-progress-piped-command-tab-scroll"
SCRIPT_VERSION="1.0.0"
PROJECT_ROOT="/Users/allisongattone/Developer/one-time-imessage-extraction"

PROGRESS_CMD="$HOME/bin/onscreen_progress_bar"
PROGRESS_SOURCE_DIR="/Users/allisongattone/Developer/local-tools/onscreen_progress_bar"

REPORT_DIR="$PROJECT_ROOT/reports/prep"
LOG_DIR="$REPORT_DIR/logs"
TMP_DIR="$PROJECT_ROOT/tmp/progress-piped-command-tab"

LOG_FILE="$LOG_DIR/progress-piped-command-tab.log"
SUMMARY_FILE="$REPORT_DIR/progress-piped-command-tab-summary.txt"
REPORT_JSON="$REPORT_DIR/progress-piped-command-tab-report.json"
FAILURE_PROMPT="$REPORT_DIR/progress-piped-command-tab-failure-prompt.txt"

WINDOWS_TO_CYCLE=4
BATCHES_PER_WINDOW=60
SCROLLS_PER_BATCH=8
PAUSE_BETWEEN_BATCHES=1
LONG_PAUSE_EVERY=10
LONG_PAUSE_SECONDS=6

mkdir -p "$REPORT_DIR" "$LOG_DIR" "$TMP_DIR"
: > "$LOG_FILE"

WARNINGS_FILE="$TMP_DIR/warnings.txt"
FAILED_FILE="$TMP_DIR/failed.txt"
: > "$WARNINGS_FILE"
: > "$FAILED_FILE"

STARTED_AT="$(date '+%Y-%m-%d %H:%M:%S')"

print_help() {
  cat <<HELP
Purpose:
  Open a real onscreen progress bar and scroll already-open Messages windows upward.

Before running:
  1. Open Messages.
  2. Open all Troy/Shane conversation windows you want loaded.
  3. Leave them open.
  4. Do not use the Mac while this runs.

Usage:
  ./scripts/01-progress-piped-command-tab-scroll.sh
  ./scripts/01-progress-piped-command-tab-scroll.sh --windows 4 --batches 60

Flags:
  --windows N       Number of open Messages windows to process. Default: 4
  --batches N       Scroll batches per window. Default: 60
  --per-batch N     Scroll keystrokes per batch. Default: 8
  --pause N         Pause between batches in seconds. Default: 1
  --long-pause N    Long iCloud loading pause every 10 batches. Default: 6
  --help            Show this help.

Notes:
  The progress bar is stdin-driven. This script pipes updates into:
  $PROGRESS_CMD

Exit codes:
  0 success
  1 completed with warnings
  64 usage error
  65 missing dependency
  66 missing project/app/tool
  70 automation failure
  130 interrupted
HELP
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --windows)
      [[ $# -ge 2 ]] || { echo "Missing value for --windows"; exit 64; }
      WINDOWS_TO_CYCLE="$2"
      shift 2
      ;;
    --batches)
      [[ $# -ge 2 ]] || { echo "Missing value for --batches"; exit 64; }
      BATCHES_PER_WINDOW="$2"
      shift 2
      ;;
    --per-batch)
      [[ $# -ge 2 ]] || { echo "Missing value for --per-batch"; exit 64; }
      SCROLLS_PER_BATCH="$2"
      shift 2
      ;;
    --pause)
      [[ $# -ge 2 ]] || { echo "Missing value for --pause"; exit 64; }
      PAUSE_BETWEEN_BATCHES="$2"
      shift 2
      ;;
    --long-pause)
      [[ $# -ge 2 ]] || { echo "Missing value for --long-pause"; exit 64; }
      LONG_PAUSE_SECONDS="$2"
      shift 2
      ;;
    --help|-h)
      print_help
      exit 0
      ;;
    *)
      echo "Unknown flag: $1"
      echo "Run: ./scripts/01-progress-piped-command-tab-scroll.sh --help"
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

warn() {
  echo "$1" >> "$WARNINGS_FILE"
  log "WARNING: $1"
}

failed() {
  echo "$1" >> "$FAILED_FILE"
  log "FAILED: $1"
}

cleanup_tmp() {
  rm -rf -- "$TMP_DIR" 2>/dev/null || true
}

write_report() {
  local result="$1"
  local detail="$2"
  local ended_at
  ended_at="$(date '+%Y-%m-%d %H:%M:%S')"

  {
    echo "RESULT: $result"
    echo "Script: $SCRIPT_NAME $SCRIPT_VERSION"
    echo "Started: $STARTED_AT"
    echo "Ended: $ended_at"
    echo
    echo "What this did:"
    echo "- Used the real stdin-driven onscreen_progress_bar pattern."
    echo "- Activated Messages."
    echo "- Used already-open Messages windows."
    echo "- Used Command+Tab to return focus toward Messages after the progress bar opens."
    echo "- Scrolled upward using Command+Up, Page Up, and Home keystrokes."
    echo "- Did not read, copy, modify, or delete Messages data."
    echo
    echo "Settings:"
    echo "- Windows to cycle: $WINDOWS_TO_CYCLE"
    echo "- Batches per window: $BATCHES_PER_WINDOW"
    echo "- Scrolls per batch: $SCROLLS_PER_BATCH"
    echo "- Pause between batches: $PAUSE_BETWEEN_BATCHES"
    echo "- Long pause every $LONG_PAUSE_EVERY batches: $LONG_PAUSE_SECONDS"
    echo
    echo "Progress command:"
    echo "$PROGRESS_CMD"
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
    echo "If Messages moved upward/loaded older content, rerun with more batches if needed:"
    echo "./scripts/01-progress-piped-command-tab-scroll.sh --windows $WINDOWS_TO_CYCLE --batches 100"
    echo
    echo "Log:"
    echo "$LOG_FILE"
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
  PROGRESS_CMD="$PROGRESS_CMD" \
  DETAIL="$detail" \
  SUMMARY_FILE="$SUMMARY_FILE" \
  LOG_FILE="$LOG_FILE" \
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
    "progress_command": os.environ["PROGRESS_CMD"],
    "warnings": read_lines(os.environ["WARNINGS_FILE"]),
    "failed_checks": read_lines(os.environ["FAILED_FILE"]),
    "detail": os.environ["DETAIL"],
    "summary_file": os.environ["SUMMARY_FILE"],
    "log_file": os.environ["LOG_FILE"],
}
pathlib.Path(os.environ["REPORT_JSON"]).write_text(json.dumps(report, indent=2), encoding="utf-8")
PY
}

fail_now() {
  local code="$1"
  local message="$2"

  failed "$message"

  cat > "$FAILURE_PROMPT" <<PROMPT
Act as a senior macOS zsh and AppleScript UI automation repair engineer.

Task:
Repair the progress-piped Command+Tab Messages scroll script.

Failure:
$message

Project root:
$PROJECT_ROOT

Log:
$LOG_FILE

Progress command:
$PROGRESS_CMD

Progress source dir:
$PROGRESS_SOURCE_DIR

Requirements:
- Use the stdin-driven progress bar correctly:
  ( echo updates ) | onscreen_progress_bar "Title"
- Use already-open Messages windows.
- Use Command+Tab to return focus toward Messages.
- Scroll upward with keyboard events.
- Do not read, copy, modify, or delete Messages data.
- Clean temporary files.
- Output one corrected copy-paste-ready zsh script.

User corrections, additions, changes, or suggestions before proceeding:
PROMPT

  pbcopy < "$FAILURE_PROMPT" 2>/dev/null || true

  write_report "FAIL" "$message"
  cat "$SUMMARY_FILE"
  cleanup_tmp
  exit "$code"
}

interrupt() {
  warn "Interrupted by user."
  write_report "PARTIAL" "Interrupted by user."
  cat "$SUMMARY_FILE"
  cleanup_tmp
  exit 130
}

trap interrupt INT TERM

run_scroll_automation() {
  local window_number="$1"
  local batch_number="$2"

  /usr/bin/osascript - "$SCROLLS_PER_BATCH" "$PAUSE_BETWEEN_BATCHES" <<'APPLESCRIPT' >> "$LOG_FILE" 2>&1
on run argv
	set scrollsPerBatch to item 1 of argv as integer
	set pauseBetweenBatches to item 2 of argv as real
	
	tell application "Messages" to activate
	delay 0.2
	
	tell application "System Events"
		-- User requested Command+Tab. This helps escape the progress bar focus back toward Messages.
		key code 48 using {command down}
		delay 0.25
		
		tell process "Messages"
			set frontmost to true
			delay 0.1
			
			repeat with s from 1 to scrollsPerBatch
				try
					key code 126 using {command down} -- Command + Up
				end try
				delay 0.04
				
				try
					key code 116 -- Page Up
				end try
				delay 0.04
				
				try
					key code 115 -- Home
				end try
				delay 0.04
			end repeat
		end tell
	end tell
	
	delay pauseBetweenBatches
end run
APPLESCRIPT
}

cycle_to_next_window() {
  /usr/bin/osascript <<'APPLESCRIPT' >> "$LOG_FILE" 2>&1
tell application "Messages" to activate
delay 0.2

tell application "System Events"
	tell process "Messages"
		set frontmost to true
		delay 0.1
		-- Command + backtick cycles windows inside the active app.
		key code 50 using {command down}
	end tell
end tell
APPLESCRIPT
}

main_workflow() {
  echo "0|5|Preflight|Checking project and tools"
  echo "log|Script started: $SCRIPT_NAME $SCRIPT_VERSION"
  echo "preview|Project: $PROJECT_ROOT"

  [[ -d "$PROJECT_ROOT" ]] || {
    echo "alert|Missing project root"
    fail_now 66 "Missing project root: $PROJECT_ROOT"
  }

  for cmd in /usr/bin/osascript /usr/bin/open /usr/bin/python3 /usr/bin/sed /bin/rm /bin/mkdir; do
    if [[ ! -x "$cmd" ]]; then
      echo "alert|Missing command: $cmd"
      fail_now 65 "Missing required command: $cmd"
    fi
  done

  if [[ ! -x "$PROGRESS_CMD" ]]; then
    echo "alert|Progress command missing: $PROGRESS_CMD"
    fail_now 66 "Progress command missing or not executable: $PROGRESS_CMD. Build/install the tool from $PROGRESS_SOURCE_DIR first."
  fi

  echo "1|5|Accessibility|Testing Terminal control"
  if ! /usr/bin/osascript <<'APPLESCRIPT' >> "$LOG_FILE" 2>&1
tell application "System Events"
	return name of first process
end tell
APPLESCRIPT
  then
    /usr/bin/open "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility" >/dev/null 2>&1 || true
    echo "alert|Terminal needs Accessibility permission"
    fail_now 70 "Terminal needs Accessibility permission. Enable Terminal under Privacy & Security → Accessibility, then rerun."
  fi

  echo "2|5|Messages|Activating Messages"
  /usr/bin/open -a Messages >> "$LOG_FILE" 2>&1 || {
    echo "alert|Could not open Messages"
    fail_now 70 "Could not open Messages."
  }

  sleep 1

  echo "preview|Do not use the Mac while this runs. It will cycle open Messages windows and scroll upward."

  echo "3|5|Scroll|Starting open-window scroll pass"
  local total_units=$((WINDOWS_TO_CYCLE * BATCHES_PER_WINDOW))
  local done_units=0

  for w in $(seq 1 "$WINDOWS_TO_CYCLE"); do
    echo "log|Processing Messages window $w of $WINDOWS_TO_CYCLE"
    echo "preview|Window $w/$WINDOWS_TO_CYCLE. Scrolling upward to encourage local iCloud loading."

    if (( w > 1 )); then
      cycle_to_next_window || warn "Could not cycle to next Messages window $w"
      sleep 1
    fi

    for b in $(seq 1 "$BATCHES_PER_WINDOW"); do
      done_units=$((done_units + 1))
      echo "$done_units|$total_units|Scroll|Window $w/$WINDOWS_TO_CYCLE, batch $b/$BATCHES_PER_WINDOW"

      run_scroll_automation "$w" "$b" || {
        echo "alert|Scroll batch failed"
        fail_now 70 "Scroll automation failed at window $w batch $b."
      }

      if (( b % LONG_PAUSE_EVERY == 0 )); then
        echo "log|Long iCloud-loading pause after window $w batch $b"
        sleep "$LONG_PAUSE_SECONDS"
      fi
    done
  done

  echo "4|5|Report|Writing summary"
  write_report "PASS" "Completed successfully."

  echo "5|5|Cleanup|Deleting temporary files"
  cleanup_tmp

  echo "preview|Finished. Summary: $SUMMARY_FILE"
  echo "done|Messages scroll prep complete"
}

main_workflow | "$PROGRESS_CMD" "Messages Local Load Prep"

cat "$SUMMARY_FILE"
open "$REPORT_DIR" >/dev/null 2>&1 || true

exit 0
