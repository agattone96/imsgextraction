One-time personal iMessage extraction project

Target people:
- Troy Burmeister
- Shane Delaney

Purpose:
Prepare and later export locally available Messages/iMessage/SMS records for these two contacts.

Important boundary:
Apple does not publicly document ~/Library/Messages/chat.db as a transcript export API.
The later export phase will use a best-effort read-only extraction from a copied local database.

This project is not a reusable public tool.
It is only for Allison Gattone's one-time local extraction.

Run order:
1. Phase 0 setup: scripts/00-setup-project.sh
2. Phase 1 prep: scripts/01-prepare-messages-local-downloads.sh
3. Phase 2 export: scripts/02-export-messages.sh

Phase 1 note:
Before export, Messages should be opened for every Troy/Shane thread and scrolled to the top so iCloud Messages can download locally.
