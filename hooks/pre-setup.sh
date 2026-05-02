#!/bin/bash
# ============================================================
# Windrose – pre-setup hook
# Runs at the very beginning of the entrypoint.
#
# Sources defaults.sh to ensure all settings have safe values,
# then runs envsubst on config templates.
# ============================================================

HOOK_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# Load default values for all game settings
log "Loading Windrose defaults..."
source "${HOOK_DIR}/defaults.sh"

log "Windrose pre-setup complete."
