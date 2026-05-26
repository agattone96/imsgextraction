# Resume State

## Current package

Phase 0 v2 package includes:

- Setup/repair script: `scripts/00-setup-project.sh`
- Phase 1 prep automation: `scripts/01-prepare-messages-local-downloads.sh`
- Config templates
- Roadmap
- Runbook

## How to check current state

1. Check setup:
   - `reports/setup/setup_summary.txt`
   - `reports/setup/setup_report.json`

2. Check prep:
   - `reports/prep/prep_summary.txt`
   - `reports/prep/prep_report.json`

3. If setup exists and Phase 1 script exists, continue with:

```zsh
cd /Users/allisongattone/Developer/one-time-imessage-extraction
./scripts/01-prepare-messages-local-downloads.sh
```

## What not to do

- Do not duplicate project folders.
- Do not rerun old faulty Phase 0 package.
- Do not manually delete reports unless you intentionally want to erase run history.
- Do not run extraction before Messages prep unless you accept potentially incomplete iCloud/local data.
