#!/bin/zsh
# Name: index-local-imessages.sh
# Purpose: Nudge macOS Spotlight indexing for locally stored Messages/iMessage files and report local Messages access status.
# Risk: LOW. Does not modify Messages data. May request Spotlight to index local Messages files.
# Writes:
#   - /Users/allisongattone/Developer/one-time-imessage-extraction/reports/index/
# Deletes:
#   - Temporary work files only.
# Network: none.
# Idempotency: SAFE TO RERUN.
# Usage:
#   ./index-local-imessages.sh
# Self-deletes: no

setopt NO_UNSET
setopt PIPE_FAIL

SCRIPT_NAME="index-local-imessages"
SCRIPT_VERSION="1.0.0"
PROJECT_ROOT="/Users/allisongattone/Developer/one-time-imessage-extraction"
REPORT_DIR="$PROJECT_ROOT/reports/index"
LOG_DIR="$REPORT_DIR/logs"
TMP_DIR="$PROJECT_ROOT/tmp/index-local-imessages"
LOG_FILE="$LOG_DIR/index.log"
PROGRESS_LOG="$LOG_DIR/progress_tool.log"
SUMMARY_FILE="$REPORT_DIR/index_summary.txt"
REPORT_JSON="$REPORT_DIR/index_report.json"
FAILURE_PROMPT="$REPORT_DIR/index_failure_prompt.txt"

PROGRESS_TOOL="/Users/allisongattone/Developer/local-tools/onscreen_progress_bar"

MESSAGES_DIR="$HOME/Library/Messages"
CHAT_DB="$MESSAGES_DIR/chat.db"

TOTAL_STEPS=8
CURRENT_STEP=0
CHANGES_MADE="NO"
WARNINGS=()
FAILED_CHECKS=()

mkdir -p "$REPORT_DIR" "$LOG_DIR" "$TMP_DIR"
CHANGES_MADE="YES"

timestamp() {
  /bin/date '+%H:%M:%S'
}

log() {
  local msg="$1"
  echo "[$(timestamp)] $msg" | /usr/bin/tee -a "$LOG_FILE"
}

progress_raw() {
  local payload="$1"

  if [[ -x "$PROGRESS_TOOL" ]]; then
    "$PROGRESS_TOOL" "$payload" >> "$PROGRESS_LOG" 2>&1 || {
      echo "[$(timestamp)] Progress tool failed for payload: $payload" >> "$PROGRESS_LOG"
    }
  else
    echo "[$(timestamp)] Progress tool unavailable: $PROGRESS_TOOL" >> "$PROGRESS_LOG"
  fi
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
  progress_raw "preview|$message"
  log "$message"
}

finish_report() {
  local result="$1"
  local detail="$2"

  {
    echo "RESULT: $result"
    echo "Script: $SCRIPT_NAME $SCRIPT_VERSION"
    echo "Changes made: $CHANGES_MADE"
    echo "Project root: $PROJECT_ROOT"
    echo
    echo "What this script did:"
    echo "- Checked local Messages folder access."
    echo "- Checked local chat.db readability."
    echo "- Checked Spotlight status."
    echo "- Attempted to enable Spotlight indexing for the home volume."
    echo "- Ran mdimport against ~/Library/Messages."
    echo "- Opened Messages."
    echo
    echo "Important limitation:"
    echo "This does not force iCloud Messages to download every message."
    echo "It only nudges macOS to index locally available Messages files."
    echo
    echo "Messages folder:"
    echo "$MESSAGES_DIR"
    echo
    echo "chat.db:"
    echo "$CHAT_DB"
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
    echo "Next manual step if export still looks incomplete:"
    echo "Open Messages, search Troy Burmeister and Shane Delaney, open every matching thread, and scroll each conversation all the way to the top."
    echo
    echo "Log:"
    echo "$LOG_FILE"
    echo
    echo "Progress log:"
    echo "$PROGRESS_LOG"
    echo
    echo "Report JSON:"
    echo "$REPORT_JSON"
  } > "$SUMMARY_FILE"

  /usr/bin/python3 - <<PY
import json
import pathlib

report = {
  "result": "$result",
  "script": "$SCRIPT_NAME",
  "version": "$SCRIPT_VERSION",
  "changes_made": "$CHANGES_MADE",
  "project_root": "$PROJECT_ROOT",
  "messages_dir": "$MESSAGES_DIR",
  "chat_db": "$CHAT_DB",
  "warnings": ${(@j: :)WARNINGS:q},
  "failed_checks": ${(@j: :)FAILED_CHECKS:q},
  "summary_file": "$SUMMARY_FILE",
  "log_file": "$LOG_FILE",
  "progress_log": "$PROGRESS_LOG",
  "limitation": "This script cannot force iCloud Messages to download every message. It only nudges Spotlight indexing for locally available Messages files."
}
pathlib.Path("$REPORT_JSON").write_text(json.dumps(report, indent=2), encoding="utf-8")
PY
}

safe_cleanup() {
  if [[ -d "$TMP_DIR" ]]; then
    /bin/rm -rf -- "$TMP_DIR"
  fi
}

fail() {
  local code="$1"
  local reason="$2"

  FAILED_CHECKS+=("$reason")

  cat > "$FAILURE_PROMPT" <<PROMPT
Act as a senior macOS zsh repair engineer.

Task:
Repair the local iMessage indexing/nudge script.

Failure:
$reason

Project root:
$PROJECT_ROOT

Log:
$LOG_FILE

Progress log:
$PROGRESS_LOG

Requirements:
- Keep the script local-only.
- Do not delete or modify Messages data.
- Keep integration with:
  /Users/allisongattone/Developer/local-tools/onscreen_progress_bar
- Preserve cleanup of temporary files.
- Do not claim it can force iCloud Messages to download everything.
- Output a corrected copy-paste-ready zsh script.

User corrections, additions, changes, or suggestions before proceeding:
PROMPT

  if command -v pbcopy >/dev/null 2>&1; then
    cat "$FAILURE_PROMPT" | pbcopy
  fi

  finish_report "FAIL" "$reason"
  safe_cleanup
  progress_raw "done|Indexing script failed."
  cat "$SUMMARY_FILE"
  exit "$code"
}

trap 'WARNINGS+=("Interrupted by user."); finish_report "PARTIAL" "Interrupted by user."; safe_cleanup; progress_raw "done|Interrupted."; cat "$SUMMARY_FILE"; exit 130' INT TERM
trap 'safe_cleanup' EXIT

progress_step "Preflight" "Checking required commands and project folder."

for cmd in /bin/date /usr/bin/tee /usr/bin/python3 /usr/bin/mdimport /usr/bin/mdutil /usr/bin/open /bin/rm /bin/mkdir; do
  if [[ ! -x "$cmd" ]]; then
    fail 65 "Missing required command: $cmd"
  fi
done

if [[ ! -d "$PROJECT_ROOT" ]]; then
  fail 66 "Project root missing: $PROJECT_ROOT. Run Phase 0 setup first."
fi

if [[ ! -d "$MESSAGES_DIR" ]]; then
  fail 66 "Messages folder missing: $MESSAGES_DIR"
fi

progress_step "Check Messages database" "Testing local chat.db readability."

if [[ -r "$CHAT_DB" ]]; then
  progress_preview "Messages database is readable."
else
  WARNINGS+=("chat.db is not readable. Full Disk Access may be missing for Terminal.")
  progress_preview "Warning: chat.db is not readable."
fi

progress_step "Check Spotlight status" "Reading Spotlight indexing status."

SPOTLIGHT_BEFORE="$TMP_DIR/spotlight_before.txt"

if /usr/bin/mdutil -s "$HOME" > "$SPOTLIGHT_BEFORE" 2>&1; then
  progress_preview "Spotlight status captured before indexing."
else
  WARNINGS+=("Could not read Spotlight status with mdutil.")
fi

progress_step "Enable Spotlight indexing" "Requesting Spotlight indexing for the home volume."

if /usr/bin/mdutil -i on "$HOME" >> "$LOG_FILE" 2>&1; then
  progress_preview "Spotlight indexing request completed."
else
  WARNINGS+=("mdutil could not enable indexing for home volume. This may require permissions or may already be managed by macOS.")
fi

progress_step "Import Messages folder" "Running mdimport on locally stored Messages files."

MDIMPORT_OUTPUT="$TMP_DIR/mdimport_messages.txt"

if /usr/bin/mdimport -r /System/Library/Spotlight/RichText.mdimporter >> "$LOG_FILE" 2>&1; then
  progress_preview "RichText importer refresh requested."
else
  WARNINGS+=("RichText importer refresh failed or was unavailable. Continuing.")
fi

if /usr/bin/mdimport "$MESSAGES_DIR" > "$MDIMPORT_OUTPUT" 2>&1; then
  progress_preview "mdimport completed for ~/Library/Messages."
else
  WARNINGS+=("mdimport returned a nonzero exit code for ~/Library/Messages. See log.")
  cat "$MDIMPORT_OUTPUT" >> "$LOG_FILE"
fi

progress_step "Open Messages" "Opening Messages so iCloud can continue local loading if needed."

if /usr/bin/open -a Messages >> "$LOG_FILE" 2>&1; then
  progress_preview "Messages opened."
else
  WARNINGS+=("Could not open Messages app.")
fi

progress_step "Check Spotlight status after" "Reading Spotlight status after indexing request."

SPOTLIGHT_AFTER="$TMP_DIR/spotlight_after.txt"

if /usr/bin/mdutil -s "$HOME" > "$SPOTLIGHT_AFTER" 2>&1; then
  progress_preview "Spotlight status captured after indexing."
else
  WARNINGS+=("Could not read Spotlight status after indexing request.")
fi

progress_step "Write report" "Saving summary and report files."

{
  echo "Spotlight status before:"
  cat "$SPOTLIGHT_BEFORE" 2>/dev/null || true
  echo
  echo "Spotlight status after:"
  cat "$SPOTLIGHT_AFTER" 2>/dev/null || true
  echo
  echo "mdimport output:"
  cat "$MDIMPORT_OUTPUT" 2>/dev/null || true
} >> "$LOG_FILE"

progress_step "Cleanup" "Deleting temporary indexing files."

safe_cleanup

if (( ${#FAILED_CHECKS[@]} > 0 )); then
  finish_report "FAIL" "One or more required checks failed."
  progress_raw "done|Indexing script failed."
  cat "$SUMMARY_FILE"
  exit 1
fi

if (( ${#WARNINGS[@]} > 0 )); then
  finish_report "PARTIAL" "Completed with warnings."
  progress_raw "done|Indexing nudge complete with warnings."
else
  finish_report "PASS" "Completed successfully."
  progress_raw "done|Indexing nudge complete."
fi

cat "$SUMMARY_FILE"

/usr/bin/open "$REPORT_DIR" >/dev/null 2>&1 || true

exit 0
