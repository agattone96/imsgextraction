#!/bin/zsh
# Name: 01-scroll-open-messages-windows-ax.sh
# Purpose: Check Accessibility permission, use currently open Messages windows, and scroll them upward using Accessibility actions while reporting progress.
# Risk: LOW. UI automation only. Does not read, copy, modify, or delete Messages data.
# Writes:
#   - reports/prep/ax-scroll-summary.txt
#   - reports/prep/ax-scroll-report.json
#   - reports/prep/logs/ax-scroll.log
#   - reports/prep/logs/progress_tool.log
# Deletes:
#   - tmp/ax-scroll-open-windows/
# Network: none.
# Idempotency: SAFE TO RERUN.
# Usage:
#   ./scripts/01-scroll-open-messages-windows-ax.sh
#   ./scripts/01-scroll-open-messages-windows-ax.sh --batches 80 --pause 1
#   ./scripts/01-scroll-open-messages-windows-ax.sh --no-progress-ui
# Self-deletes: no

setopt NO_UNSET
setopt PIPE_FAIL

SCRIPT_NAME="01-scroll-open-messages-windows-ax"
SCRIPT_VERSION="1.0.0"
PROJECT_ROOT="/Users/allisongattone/Developer/one-time-imessage-extraction"
PROGRESS_TOOL="/Users/allisongattone/Developer/local-tools/onscreen_progress_bar"

REPORT_DIR="$PROJECT_ROOT/reports/prep"
LOG_DIR="$REPORT_DIR/logs"
TMP_DIR="$PROJECT_ROOT/tmp/ax-scroll-open-windows"

LOG_FILE="$LOG_DIR/ax-scroll.log"
PROGRESS_LOG="$LOG_DIR/progress_tool.log"
SUMMARY_FILE="$REPORT_DIR/ax-scroll-summary.txt"
REPORT_JSON="$REPORT_DIR/ax-scroll-report.json"
FAILURE_PROMPT="$REPORT_DIR/ax-scroll-failure-prompt.txt"

BATCHES=60
SCROLLS_PER_BATCH=8
PAUSE_SECONDS=1
LONG_PAUSE_EVERY=10
LONG_PAUSE_SECONDS=6
USE_PROGRESS_UI="YES"

WARNINGS_FILE="$TMP_DIR/warnings.txt"
FAILED_FILE="$TMP_DIR/failed_checks.txt"
PROGRESS_OK_FILE="$TMP_DIR/progress_ok.txt"
WINDOW_COUNT_FILE="$TMP_DIR/window_count.txt"
STARTED_AT="$(date '+%Y-%m-%d %H:%M:%S')"

print_help() {
  cat <<HELP
Purpose:
  Uses currently open Messages windows and scrolls upward with Accessibility actions.

Before running:
  1. Open Messages.
  2. Open the Troy/Shane conversation windows you want loaded.
  3. Leave those Messages windows open.
  4. Do not use the Mac while this runs.

Usage:
  ./scripts/01-scroll-open-messages-windows-ax.sh
  ./scripts/01-scroll-open-messages-windows-ax.sh --batches 80 --pause 1
  ./scripts/01-scroll-open-messages-windows-ax.sh --no-progress-ui

Flags:
  --batches N        Number of scroll batches per window. Default: 60
  --per-batch N      Accessibility scroll actions per batch. Default: 8
  --pause N          Seconds between batches. Default: 1
  --long-pause N     Longer iCloud loading pause every 10 batches. Default: 6
  --no-progress-ui   Disable progress bar calls.
  --help             Show this help.

Exit codes:
  0 success
  1 completed with warnings
  64 usage error
  65 missing dependency
  66 missing project/app
  70 automation failure
  130 interrupted
HELP
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --batches)
      [[ $# -ge 2 ]] || { echo "Missing value for --batches"; exit 64; }
      BATCHES="$2"
      shift 2
      ;;
    --per-batch)
      [[ $# -ge 2 ]] || { echo "Missing value for --per-batch"; exit 64; }
      SCROLLS_PER_BATCH="$2"
      shift 2
      ;;
    --pause)
      [[ $# -ge 2 ]] || { echo "Missing value for --pause"; exit 64; }
      PAUSE_SECONDS="$2"
      shift 2
      ;;
    --long-pause)
      [[ $# -ge 2 ]] || { echo "Missing value for --long-pause"; exit 64; }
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
      echo "Run: ./scripts/01-scroll-open-messages-windows-ax.sh --help"
      exit 64
      ;;
  esac
done

mkdir -p "$REPORT_DIR" "$LOG_DIR" "$TMP_DIR"
: > "$LOG_FILE"
: > "$PROGRESS_LOG"
: > "$WARNINGS_FILE"
: > "$FAILED_FILE"
: > "$PROGRESS_OK_FILE"
: > "$WINDOW_COUNT_FILE"

timestamp() {
  date '+%H:%M:%S'
}

log() {
  local message="$1"
  echo "[$(timestamp)] $message" >> "$LOG_FILE"
}

terminal_note() {
  local message="$1"
  echo "[$(timestamp)] $message"
  log "$message"
}

add_warning() {
  local message="$1"
  echo "$message" >> "$WARNINGS_FILE"
  log "WARNING: $message"
}

add_failed() {
  local message="$1"
  echo "$message" >> "$FAILED_FILE"
  log "FAILED: $message"
}

progress_raw() {
  local payload="$1"

  if [[ "$USE_PROGRESS_UI" != "YES" ]]; then
    return 0
  fi

  if [[ ! -x "$PROGRESS_TOOL" ]]; then
    echo "[$(timestamp)] Progress tool missing or not executable: $PROGRESS_TOOL" >> "$PROGRESS_LOG"
    return 0
  fi

  "$PROGRESS_TOOL" "$payload" >> "$PROGRESS_LOG" 2>&1
  local code=$?

  if [[ $code -eq 0 ]]; then
    echo "OK" > "$PROGRESS_OK_FILE"
  else
    echo "[$(timestamp)] Progress tool failed with exit $code for payload: $payload" >> "$PROGRESS_LOG"
  fi

  return 0
}

progress_phase() {
  local current="$1"
  local total="$2"
  local stage="$3"
  local message="$4"

  terminal_note "[$current/$total] $stage — $message"
  progress_raw "$current|$total|$stage|$message"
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
  local result="$1"
  local detail="$2"
  local ended_at
  ended_at="$(date '+%Y-%m-%d %H:%M:%S')"

  local warning_count failed_count progress_status window_count
  warning_count="$(grep -c . "$WARNINGS_FILE" 2>/dev/null || echo 0)"
  failed_count="$(grep -c . "$FAILED_FILE" 2>/dev/null || echo 0)"
  window_count="$(cat "$WINDOW_COUNT_FILE" 2>/dev/null || echo 0)"

  if [[ -s "$PROGRESS_OK_FILE" ]]; then
    progress_status="called_successfully"
  else
    progress_status="not_confirmed"
  fi

  {
    echo "RESULT: $result"
    echo "Script: $SCRIPT_NAME $SCRIPT_VERSION"
    echo "Started: $STARTED_AT"
    echo "Ended: $ended_at"
    echo "Project root: $PROJECT_ROOT"
    echo
    echo "What this did:"
    echo "- Checked Terminal/System Events Accessibility control."
    echo "- Checked the progress bar tool."
    echo "- Used currently open Messages windows already on screen."
    echo "- Tried Accessibility scroll actions on each Messages window."
    echo "- Did not read, copy, modify, or delete Messages data."
    echo
    echo "Settings:"
    echo "- Batches per window: $BATCHES"
    echo "- Scroll actions per batch: $SCROLLS_PER_BATCH"
    echo "- Pause between batches: $PAUSE_SECONDS second(s)"
    echo "- Long pause every $LONG_PAUSE_EVERY batches: $LONG_PAUSE_SECONDS second(s)"
    echo
    echo "Messages windows detected:"
    echo "$window_count"
    echo
    echo "Progress bar status:"
    echo "$progress_status"
    echo
    echo "Warnings:"
    if [[ "$warning_count" == "0" ]]; then
      echo "- none"
    else
      sed 's/^/- /' "$WARNINGS_FILE"
    fi
    echo
    echo "Failed checks:"
    if [[ "$failed_count" == "0" ]]; then
      echo "- none"
    else
      sed 's/^/- /' "$FAILED_FILE"
    fi
    echo
    echo "Detail:"
    echo "$detail"
    echo
    echo "Next:"
    echo "- If this worked, open any remaining Troy/Shane Messages windows and rerun it."
    echo "- If the progress bar still does not appear, zip the progress tool with the command below and upload it:"
    echo "  cd /Users/allisongattone/Developer/local-tools && zip -r ~/Desktop/onscreen_progress_bar.zip onscreen_progress_bar"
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
  PROJECT_ROOT="$PROJECT_ROOT" \
  BATCHES="$BATCHES" \
  SCROLLS_PER_BATCH="$SCROLLS_PER_BATCH" \
  PAUSE_SECONDS="$PAUSE_SECONDS" \
  LONG_PAUSE_SECONDS="$LONG_PAUSE_SECONDS" \
  WINDOW_COUNT="$window_count" \
  PROGRESS_STATUS="$progress_status" \
  SUMMARY_FILE="$SUMMARY_FILE" \
  LOG_FILE="$LOG_FILE" \
  PROGRESS_LOG="$PROGRESS_LOG" \
  WARNINGS_FILE="$WARNINGS_FILE" \
  FAILED_FILE="$FAILED_FILE" \
  DETAIL="$detail" \
  /usr/bin/python3 <<'PY'
import json
import os
import pathlib

def lines(path):
    p = pathlib.Path(path)
    if not p.exists():
        return []
    return [line.strip() for line in p.read_text(encoding="utf-8", errors="replace").splitlines() if line.strip()]

report = {
    "result": os.environ["RESULT"],
    "script": os.environ["SCRIPT_NAME"],
    "version": os.environ["SCRIPT_VERSION"],
    "started_at": os.environ["STARTED_AT"],
    "ended_at": os.environ["ENDED_AT"],
    "project_root": os.environ["PROJECT_ROOT"],
    "settings": {
        "batches_per_window": int(os.environ["BATCHES"]),
        "scroll_actions_per_batch": int(os.environ["SCROLLS_PER_BATCH"]),
        "pause_seconds": float(os.environ["PAUSE_SECONDS"]),
        "long_pause_seconds": float(os.environ["LONG_PAUSE_SECONDS"]),
    },
    "messages_windows_detected": int(os.environ["WINDOW_COUNT"]),
    "progress_bar_status": os.environ["PROGRESS_STATUS"],
    "warnings": lines(os.environ["WARNINGS_FILE"]),
    "failed_checks": lines(os.environ["FAILED_FILE"]),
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

  add_failed "$message"

  cat > "$FAILURE_PROMPT" <<PROMPT
Act as a senior macOS zsh and AppleScript Accessibility automation repair engineer.

Task:
Repair the open Messages windows Accessibility-scroll script.

Failure:
$message

Project root:
$PROJECT_ROOT

Log:
$LOG_FILE

Progress log:
$PROGRESS_LOG

Requirements:
- Keep it simple.
- Use the Messages windows already open on screen.
- Use Accessibility scroll actions, not Messages search.
- Use the local progress bar:
  /Users/allisongattone/Developer/local-tools/onscreen_progress_bar
- If the progress bar API is wrong, diagnose it from the uploaded/inspected tool.
- Do not read, copy, modify, or delete Messages data.
- Clean temporary files after run.
- Output one corrected copy-paste-ready zsh script.

User corrections, additions, changes, or suggestions before proceeding:
PROMPT

  if command -v pbcopy >/dev/null 2>&1; then
    cat "$FAILURE_PROMPT" | pbcopy
  fi

  write_report "FAIL" "$message"
  progress_raw "done|AX scroll failed"
  cat "$SUMMARY_FILE"
  cleanup_tmp
  exit "$code"
}

on_interrupt() {
  add_warning "Interrupted by user."
  write_report "PARTIAL" "Interrupted by user."
  progress_raw "done|Interrupted"
  cat "$SUMMARY_FILE"
  cleanup_tmp
  exit 130
}

trap on_interrupt INT TERM

progress_phase 1 6 "Preflight" "Checking project, tools, and progress bar."

if [[ ! -d "$PROJECT_ROOT" ]]; then
  fail 66 "Project root missing: $PROJECT_ROOT"
fi

for cmd in /usr/bin/osascript /usr/bin/python3 /usr/bin/open /usr/bin/tee /bin/rm /bin/mkdir /usr/bin/grep /usr/bin/sed; do
  if [[ ! -x "$cmd" ]]; then
    fail 65 "Missing required command: $cmd"
  fi
done

if [[ ! -d "/System/Applications/Messages.app" && ! -d "/Applications/Messages.app" ]]; then
  fail 66 "Messages.app not found."
fi

if [[ ! -e "$PROGRESS_TOOL" ]]; then
  add_warning "Progress tool path does not exist: $PROGRESS_TOOL"
elif [[ ! -x "$PROGRESS_TOOL" ]]; then
  add_warning "Progress tool exists but is not executable: $PROGRESS_TOOL"
else
  progress_raw "preview|Progress bar test from AX scroll script"
fi

progress_phase 2 6 "Permission check" "Testing Terminal Accessibility control."

if ! /usr/bin/osascript <<'APPLESCRIPT' >> "$LOG_FILE" 2>&1
tell application "System Events"
	return name of first process
end tell
APPLESCRIPT
then
  /usr/bin/open "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility" >/dev/null 2>&1 || true
  fail 70 "Terminal does not appear to have Accessibility permission. Enable Terminal under Privacy & Security → Accessibility, then rerun."
fi

progress_phase 3 6 "Activate Messages" "Using Messages windows already open on screen."

if ! /usr/bin/open -a Messages >> "$LOG_FILE" 2>&1; then
  fail 70 "Failed to activate Messages."
fi

sleep 1

progress_phase 4 6 "Detect windows" "Counting open Messages windows."

WINDOW_COUNT="$(/usr/bin/osascript <<'APPLESCRIPT' 2>> "$LOG_FILE"
tell application "Messages" to activate
delay 0.5
tell application "System Events"
	tell process "Messages"
		return count of windows
	end tell
end tell
APPLESCRIPT
)"

WINDOW_COUNT="${WINDOW_COUNT//[^0-9]/}"

if [[ -z "$WINDOW_COUNT" ]]; then
  WINDOW_COUNT="0"
fi

echo "$WINDOW_COUNT" > "$WINDOW_COUNT_FILE"

if (( WINDOW_COUNT < 1 )); then
  fail 70 "No open Messages windows detected. Open the Troy/Shane conversation windows first, then rerun."
fi

progress_preview "Detected $WINDOW_COUNT open Messages window(s)."

progress_phase 5 6 "Scroll windows" "Running Accessibility scroll actions on each Messages window."

AX_RESULT="$TMP_DIR/ax_scroll_result.txt"

if ! /usr/bin/osascript - "$BATCHES" "$SCROLLS_PER_BATCH" "$PAUSE_SECONDS" "$LONG_PAUSE_EVERY" "$LONG_PAUSE_SECONDS" <<'APPLESCRIPT' > "$AX_RESULT" 2>> "$LOG_FILE"
on collectScrollAreas(theElement, foundList)
	tell application "System Events"
		try
			if role of theElement is "AXScrollArea" then
				set end of foundList to theElement
			end if
		end try
		
		try
			set childElements to UI elements of theElement
			repeat with childElement in childElements
				set foundList to my collectScrollAreas(childElement, foundList)
			end repeat
		end try
	end tell
	
	return foundList
end collectScrollAreas

on run argv
	set batchCount to item 1 of argv as integer
	set scrollsPerBatch to item 2 of argv as integer
	set pauseSeconds to item 3 of argv as real
	set longPauseEvery to item 4 of argv as integer
	set longPauseSeconds to item 5 of argv as real
	
	set totalActions to 0
	set windowReports to {}
	
	tell application "Messages" to activate
	delay 1
	
	tell application "System Events"
		tell process "Messages"
			set frontmost to true
			delay 1
			
			set messageWindows to windows
			set windowCount to count of messageWindows
			
			repeat with wIndex from 1 to windowCount
				set targetWindow to item wIndex of messageWindows
				
				try
					perform action "AXRaise" of targetWindow
				end try
				
				delay 0.5
				
				set scrollAreas to my collectScrollAreas(targetWindow, {})
				set scrollAreaCount to count of scrollAreas
				
				if scrollAreaCount is 0 then
					set end of windowReports to "Window " & wIndex & ": no AXScrollArea found"
				else
					set primaryScrollArea to item scrollAreaCount of scrollAreas
					set windowActions to 0
					
					repeat with b from 1 to batchCount
						repeat with s from 1 to scrollsPerBatch
							try
								perform action "AXScrollUp" of primaryScrollArea
								set totalActions to totalActions + 1
								set windowActions to windowActions + 1
							on error
								try
									perform action "AXScrollToVisible" of primaryScrollArea
								end try
							end try
						end repeat
						
						delay pauseSeconds
						
						if b mod longPauseEvery = 0 then
							delay longPauseSeconds
						end if
					end repeat
					
					set end of windowReports to "Window " & wIndex & ": scroll areas=" & scrollAreaCount & ", AXScrollUp actions=" & windowActions
				end if
			end repeat
		end tell
	end tell
	
	set outputText to "Messages windows processed: " & windowCount & linefeed
	set outputText to outputText & "Total AXScrollUp actions: " & totalActions & linefeed
	
	repeat with reportLine in windowReports
		set outputText to outputText & reportLine & linefeed
	end repeat
	
	return outputText
end run
APPLESCRIPT
then
  fail 70 "Accessibility scroll automation failed. Check Accessibility permission and Messages window focus."
fi

cat "$AX_RESULT" >> "$LOG_FILE"
progress_preview "$(head -n 1 "$AX_RESULT" 2>/dev/null || echo "AX scroll completed.")"

progress_phase 6 6 "Report" "Writing summary and cleaning temporary files."

if grep -q "no AXScrollArea found" "$AX_RESULT" 2>/dev/null; then
  add_warning "One or more Messages windows did not expose an AXScrollArea."
fi

if [[ ! -s "$PROGRESS_OK_FILE" && "$USE_PROGRESS_UI" == "YES" ]]; then
  add_warning "Progress bar was not confirmed as successfully called. Zip/upload the tool if you want me to inspect its expected usage."
fi

if [[ -s "$FAILED_FILE" ]]; then
  write_report "FAIL" "Completed with failed checks."
  progress_raw "done|AX scroll failed"
  cat "$SUMMARY_FILE"
  cleanup_tmp
  exit 1
elif [[ -s "$WARNINGS_FILE" ]]; then
  write_report "PARTIAL" "Completed with warnings."
  progress_raw "done|AX scroll complete with warnings"
  cat "$SUMMARY_FILE"
  cleanup_tmp
  /usr/bin/open "$REPORT_DIR" >/dev/null 2>&1 || true
  exit 1
else
  write_report "PASS" "Completed successfully."
  progress_raw "done|AX scroll complete"
  cat "$SUMMARY_FILE"
  cleanup_tmp
  /usr/bin/open "$REPORT_DIR" >/dev/null 2>&1 || true
  exit 0
fi
