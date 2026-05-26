# Runbook

## 1. Install/repair Phase 0 project foundation

From the unzipped package folder:

```zsh
chmod +x scripts/00-setup-project.sh
./scripts/00-setup-project.sh
```

This creates or repairs:

`/Users/allisongattone/Developer/one-time-imessage-extraction`

It does not overwrite existing edited files. If a bundled file differs from an existing project file, it writes a `.candidate-from-phase0-v2` file instead.

## 2. Review search terms before Phase 1

Open:

`/Users/allisongattone/Developer/one-time-imessage-extraction/config/prep_search_terms.txt`

Add any known old Troy/Shane numbers or emails, especially for Shane if he appears in Messages under multiple labels.

## 3. Run Phase 1 prep automation

```zsh
cd /Users/allisongattone/Developer/one-time-imessage-extraction
./scripts/01-prepare-messages-local-downloads.sh
```

Do not use the Mac while it runs. It controls Messages through UI automation.

## 4. Review Phase 1 report

Open:

`reports/prep/prep_summary.txt`

If it says PARTIAL or looks suspicious, manually open Messages, search each configured term, open every Troy/Shane thread, and scroll each to the top.

## 5. Phase 2 export

Phase 2 is not included in this package yet. Build/run it only after Phase 1 prep is complete.
