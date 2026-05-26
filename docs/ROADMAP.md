# One-Time iMessage Extraction Roadmap

## Project home

`/Users/allisongattone/Developer/one-time-imessage-extraction`

## Purpose

One-time personal local extraction of messages between Allison and:

- Troy Burmeister
- Shane Delaney

The project must not become a reusable public product. The goal is to prepare local iCloud Messages data, export locally available messages, make the output readable, and clean up temporary files.

## Phase 0 — Setup / Repair Foundation

Status after this package: included.

Responsibilities:

- Create the project folder.
- Inspect existing files before writing anything.
- Avoid overwriting edits.
- Write candidate files only when a file already exists and differs.
- Create config, docs, scripts, and report folders.
- Verify built-in tools.
- Verify progress bar tool if available.
- Check Messages database readability for later export.
- Check Accessibility/System Events for Phase 1 UI automation.

## Phase 1 — Messages Local Download Prep

Status after this package: included.

Responsibilities:

- Open Messages.
- Search configured Troy/Shane terms.
- Open best-effort matching thread/result.
- Scroll upward repeatedly to encourage iCloud Messages to load locally.
- Save prep summary/report/logs.
- Clean temporary files.

Important limitation: Phase 1 cannot prove iCloud downloaded every message. It automates the practical manual step.

## Phase 2 — Extraction / Export

Status: not included yet.

Responsibilities:

- Copy `~/Library/Messages/chat.db`, WAL, and SHM into a temporary work area.
- Read Contacts handles for Troy and Shane.
- Read optional `config/manual_handles.tsv`.
- Normalize phone/email variants.
- Match against Messages handles.
- Export readable Markdown and text transcripts.
- Export CSV and handle audit.
- Delete copied database and all temporary files.
- Preserve only explicit final outputs and logs.

## Resume rule

If work stops, open:

- `docs/RESUME_STATE.md`
- `reports/setup/setup_summary.txt`
- `reports/prep/prep_summary.txt` if Phase 1 has run

Then continue from the next incomplete phase.
