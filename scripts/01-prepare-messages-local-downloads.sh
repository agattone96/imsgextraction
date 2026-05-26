#!/bin/zsh
# Name: 01-prepare-messages-local-downloads.sh
# Purpose: Phase 1 best-effort Messages UI automation to open Troy/Shane conversations and scroll upward to encourage iCloud local download.
# Risk: LOW. UI automation only. Does not read chat.db or export messages.
# Writes: reports/prep/prep_summary.txt, prep_report.json, logs.
# Deletes: temporary prep files only.
# Network: none.
# Idempotency: SAFE TO RERUN.
# Usage: ./scripts/01-prepare-messages-local-downloads.sh
# Self-deletes: no
# Script version: 1.0.0
# Generated date: 2026-05-21
# Compatible macOS: Tahoe 26.5

setopt NO_UNSET
setopt PIPE_FAIL

PROJECT_ROOT="${0:A:h:h}"
PROGRESS_TOOL="/Users/allisongattone/Developer/local-tools/onscreen_progress_bar"
RUN_ID="$(/bin/date +%Y%m%d-%H%M%S)"
REPORT_ROOT="$PROJECT_ROOT/reports/prep"
LOG_DIR="$REPORT_ROOT/logs"
LOG_FILE="$LOG_DIR/prep.log"
PROGRESS_LOG="$LOG_DIR/progress_tool.log"
SUMMARY_FILE="$REPORT_ROOT/prep_summary.txt"
REPORT_JSON="$REPORT_ROOT/prep_report.json"
FAILURE_PROMPT="$REPORT_ROOT/prep_failure_prompt.txt"
TMP_DIR="$PROJECT_ROOT/tmp/prep-$RUN_ID"
SEARCH_TERMS_FILE="$PROJECT_ROOT/config/prep_search_terms.txt"
TOTAL_STEPS=7
CURRENT_STEP=0
RESULT="PASS"
WARNINGS=()
ATTEMPTED=()

# Conservative defaults. Edit only if the UI needs more time.
MAX_SCROLL_ATTEMPTS=180
SCROLL_PAUSE_SECONDS=1
LOAD_PAUSE_SECONDS=3

mkdir -p "$LOG_DIR" "$TMP_DIR"

log() {
  local msg="$1"
  local ts
  ts="$(/bin/date '+%H:%M:%S')"
  /bin/echo "[$ts] $msg" | /usr/bin/tee -a "$LOG_FILE"
}

progress() {
  local stage="$1"
  local msg="$2"
  CURRENT_STEP=$((CURRENT_STEP + 1))
  log "[$CURRENT_STEP/$TOTAL_STEPS] $stage — $msg"
  if [[ -x "$PROGRESS_TOOL" ]]; then
    "$PROGRESS_TOOL" "$CURRENT_STEP|$TOTAL_STEPS|$stage|$msg" >> "$PROGRESS_LOG" 2>&1 || true
  fi
}

warn() {
  WARNINGS+=("$1")
  RESULT="PARTIAL"
  log "Warning: $1"
}

cleanup() {
  [[ -d "$TMP_DIR" ]] && /bin/rm -rf "$TMP_DIR"
  /bin/rmdir "$PROJECT_ROOT/tmp" >/dev/null 2>&1 || true
}

write_reports() {
  export RESULT RUN_ID PROJECT_ROOT LOG_FILE PROGRESS_LOG SUMMARY_FILE REPORT_JSON FAILURE_PROMPT MAX_SCROLL_ATTEMPTS SCROLL_PAUSE_SECONDS LOAD_PAUSE_SECONDS
  export WARNINGS_JOINED="${(pj:\n:)WARNINGS}"
  export ATTEMPTED_JOINED="${(pj:\n:)ATTEMPTED}"
  /usr/bin/python3 <<'PY'
import json, os, pathlib

def lines(name):
    return [x for x in os.environ.get(name, "").split("\n") if x]
warnings = lines("WARNINGS_JOINED")
attempted = lines("ATTEMPTED_JOINED")
summary = [
    f"RESULT: {os.environ['RESULT']}",
    "Phase: 1 — Messages local-download preparation automation",
    f"Project root: {os.environ['PROJECT_ROOT']}",
    "",
    "What happened:",
    "- Messages was opened by UI automation.",
    "- The configured search terms were attempted.",
    "- The script used repeated upward scroll events to encourage iCloud Messages to load locally.",
    "",
    "Important limitation:",
    "This script cannot prove iCloud downloaded every message. It is a best-effort automation of the manual prep step.",
    "",
    "Search terms attempted:",
    *(f"- {x}" for x in attempted),
    "- none" if not attempted else "",
    "",
    "Scroll settings:",
    f"- Max scroll attempts per term: {os.environ['MAX_SCROLL_ATTEMPTS']}",
    f"- Pause between scrolls: {os.environ['SCROLL_PAUSE_SECONDS']} second(s)",
    f"- Load pause after opening/searching: {os.environ['LOAD_PAUSE_SECONDS']} second(s)",
    "",
    "Warnings:",
    *(f"- {x}" for x in warnings),
    "- none" if not warnings else "",
    "",
    "Manual fallback if results look incomplete:",
    "1. Open Messages.",
    "2. Search Troy Burmeister, Troy, Burmeister, Shane Delaney, Shane, Delaney, plus any old known numbers/emails.",
    "3. Open every conversation that appears to belong to either person.",
    "4. Scroll each one all the way to the top and wait until older messages stop loading.",
    "5. Then run Phase 2 export.",
    "",
    "Next phase:",
    "Phase 2 export script: scripts/02-export-messages.sh (not included in Phase 0/1 package yet).",
    "",
    f"Log: {os.environ['LOG_FILE']}",
    f"Progress log: {os.environ['PROGRESS_LOG']}",
    f"Report JSON: {os.environ['REPORT_JSON']}",
]
cleaned=[]
for line in summary:
    if line == "- none" and cleaned and cleaned[-1].startswith("- "):
        continue
    cleaned.append(line)
pathlib.Path(os.environ['SUMMARY_FILE']).write_text("\n".join(cleaned)+"\n", encoding='utf-8')
report = {
    "result": os.environ['RESULT'],
    "phase": "1-prep-messages-local-downloads",
    "project_root": os.environ['PROJECT_ROOT'],
    "run_id": os.environ['RUN_ID'],
    "attempted_search_terms": attempted,
    "warnings": warnings,
    "max_scroll_attempts": int(os.environ['MAX_SCROLL_ATTEMPTS']),
    "scroll_pause_seconds": int(os.environ['SCROLL_PAUSE_SECONDS']),
    "load_pause_seconds": int(os.environ['LOAD_PAUSE_SECONDS']),
    "log_file": os.environ['LOG_FILE'],
    "progress_log": os.environ['PROGRESS_LOG'],
    "summary_file": os.environ['SUMMARY_FILE'],
    "safe_to_paste_into_another_llm": "YES",
    "contains_secrets": "NO",
    "contains_local_paths": "YES",
    "contains_personal_data": "YES",
}
pathlib.Path(os.environ['REPORT_JSON']).write_text(json.dumps(report, indent=2), encoding='utf-8')
PY
}

fail() {
  local msg="$1"
  RESULT="FAIL"
  warn "$msg"
  cat > "$FAILURE_PROMPT" <<PROMPT
Act as a senior macOS AppleScript/zsh UI automation repair engineer.

Task:
Repair Phase 1 Messages local-download preparation automation.

Use only actual files/logs from this run.
Do not guess.
Do not read or modify Messages chat.db.

Failure:
$msg

Project root:
$PROJECT_ROOT

Log:
$LOG_FILE

Progress log:
$PROGRESS_LOG

Summary:
$SUMMARY_FILE

Requirements:
- Keep this as a one-time personal local extraction project.
- Preserve cleanup behavior.
- Keep /Users/allisongattone/Developer/local-tools/onscreen_progress_bar integration non-fatal.
- Do not overbuild into a reusable product.
- Output a minimal corrected script.

User corrections, additions, changes, or suggestions before proceeding:
PROMPT
  write_reports
  command -v pbcopy >/dev/null 2>&1 && cat "$FAILURE_PROMPT" | pbcopy
  cleanup
  cat "$SUMMARY_FILE"
  exit 2
}
trap 'fail "Interrupted by user."' INT TERM
trap cleanup EXIT

progress "Preflight" "Checking project files and Accessibility basics."
if [[ ! -f "$SEARCH_TERMS_FILE" ]]; then
  fail "Missing search terms file: $SEARCH_TERMS_FILE"
fi
if ! /usr/bin/osascript -e 'tell application "System Events" to return name of first process' >/dev/null 2>>"$LOG_FILE"; then
  fail "System Events/Accessibility access failed. Enable Terminal in System Settings → Privacy & Security → Accessibility."
fi

progress "Open Messages" "Opening Messages and letting it settle."
/usr/bin/open -a Messages >/dev/null 2>&1 || fail "Could not open Messages.app."
/bin/sleep "$LOAD_PAUSE_SECONDS"

progress "Load search terms" "Reading configured Troy/Shane search terms."
SEARCH_TERMS=()
while IFS= read -r line || [[ -n "$line" ]]; do
  line="${line%%#*}"
  line="${line## }"
  line="${line%% }"
  [[ -z "$line" ]] && continue
  SEARCH_TERMS+=("$line")
done < "$SEARCH_TERMS_FILE"
if [[ ${#SEARCH_TERMS[@]} -eq 0 ]]; then
  fail "No search terms found in $SEARCH_TERMS_FILE"
fi
log "Search terms: ${SEARCH_TERMS[*]}"

progress "Automate searches" "Searching each term and opening best-effort results."
for term in "${SEARCH_TERMS[@]}"; do
  ATTEMPTED+=("$term")
  log "Attempting search term: $term"
  TERM_ESCAPED="$term" MAX_SCROLL_ATTEMPTS="$MAX_SCROLL_ATTEMPTS" SCROLL_PAUSE_SECONDS="$SCROLL_PAUSE_SECONDS" LOAD_PAUSE_SECONDS="$LOAD_PAUSE_SECONDS" /usr/bin/osascript <<'APPLESCRIPT' >> "$LOG_FILE" 2>&1
set searchTerm to system attribute "TERM_ESCAPED"
set maxScrollAttempts to (system attribute "MAX_SCROLL_ATTEMPTS") as integer
set scrollPauseSeconds to (system attribute "SCROLL_PAUSE_SECONDS") as integer
set loadPauseSeconds to (system attribute "LOAD_PAUSE_SECONDS") as integer

tell application "Messages" to activate
delay loadPauseSeconds

tell application "System Events"
  tell process "Messages"
    set frontmost to true
    delay 1
    keystroke "f" using {command down}
    delay 0.5
    keystroke searchTerm
    delay loadPauseSeconds
    key code 36
    delay loadPauseSeconds
    repeat with i from 1 to maxScrollAttempts
      key code 126 using {command down}
      delay scrollPauseSeconds
    end repeat
  end tell
end tell
APPLESCRIPT
  code=$?
  if [[ $code -ne 0 ]]; then
    warn "Automation returned exit code $code for search term: $term"
  fi
done

progress "Settle downloads" "Waiting briefly after scrolling attempts."
/bin/sleep 5

progress "Write reports" "Saving prep summary and JSON report."
write_reports

progress "Open prep report" "Opening prep report folder."
/usr/bin/open "$REPORT_ROOT" >/dev/null 2>&1 || true
cat "$SUMMARY_FILE"

log "RESULT: $RESULT"
exit 0
