#!/bin/bash
# ============================================================
# Windrose – post-config hook
# Generates ServerDescription.json from environment variables.
#
# Windrose uses JSON config files instead of INI. This hook
# generates the JSON from env vars after defaults are loaded.
#
# Config paths:
#   ServerDescription.json -> Root of server directory
#   WorldDescription.json  -> Auto-generated on first start
# ============================================================

SERVER_DIR="${STEAM_INSTALL_DIR:-/home/steam/serverdata}"
# Windrose reads ServerDescription.json from the R5/ subdirectory
CONFIG_FILE="${SERVER_DIR}/R5/ServerDescription.json"

# ── Generate ServerDescription.json ─────────────────────────
# Create target directory if it does not exist yet (first start,
# before SteamCMD has downloaded the game files).
mkdir -p "$(dirname "${CONFIG_FILE}")"

if [ -d "${SERVER_DIR}" ]; then
    log "Generating Windrose ServerDescription.json..."

    # Determine boolean values for JSON
    IS_PASSWORD_PROTECTED="false"
    if [ -n "${Password:-}" ] && [ "${Password}" != "" ]; then
        IS_PASSWORD_PROTECTED="true"
    fi

    # Use existing PersistentServerId and InviteCode if config exists,
    # otherwise let the server generate them on first start
    PERSISTENT_ID=""
    INVITE_CODE=""
    if [ -f "${CONFIG_FILE}" ]; then
        PERSISTENT_ID=$(grep -o '"PersistentServerId"[[:space:]]*:[[:space:]]*"[^"]*"' "${CONFIG_FILE}" 2>/dev/null | head -1 | sed 's/.*: *"//;s/"$//' || echo "")
        INVITE_CODE=$(grep -o '"InviteCode"[[:space:]]*:[[:space:]]*"[^"]*"' "${CONFIG_FILE}" 2>/dev/null | head -1 | sed 's/.*: *"//;s/"$//' || echo "")
    fi

    # Build the JSON config
    cat > "${CONFIG_FILE}" << JSONEOF
{
    "Version": 1,
    "ServerDescription_Persistent": {
        "PersistentServerId": "${PERSISTENT_ID}",
        "InviteCode": "${INVITE_CODE}",
        "IsPasswordProtected": ${IS_PASSWORD_PROTECTED},
        "Password": "${Password:-}",
        "ServerName": "${ServerName:-}",
        "MaxPlayerCount": ${MaxPlayerCount:-4},
        "UserSelectedRegion": "${UserSelectedRegion:-EU}",
        "UseDirectConnection": ${UseDirectConnection:-true},
        "DirectConnectionServerAddress": "${DirectConnectionServerAddress:-0.0.0.0}",
        "DirectConnectionServerPort": ${DirectConnectionServerPort:-7777},
        "DirectConnectionProxyAddress": "${DirectConnectionProxyAddress:-0.0.0.0}"
    }
}
JSONEOF

    log "ServerDescription.json written to ${CONFIG_FILE}"
else
    log "Server directory not found yet, skipping config generation."
fi

# ── Prepare Directories ─────────────────────────────────────
# Windrose directory structure (all under R5/):
#   R5/Saved/SaveProfiles/Default/RocksDB/<Version>/Worlds/<WorldID>/
#   R5/Saved/SaveProfiles/Default_Backups/
#   R5/Saved/Logs/
SAVED_DIR="${SERVER_DIR}/R5/Saved"
SAVE_PROFILES="${SAVED_DIR}/SaveProfiles/Default"
BACKUP_DIR="${SERVER_DIR}/backups"
LOG_DIR="${SAVED_DIR}/Logs"

log "Preparing Windrose directories..."
mkdir -p "${SAVE_PROFILES}"
mkdir -p "${SAVED_DIR}/SaveProfiles/Default_Backups"
mkdir -p "${BACKUP_DIR}"
mkdir -p "${LOG_DIR}"

log "Windrose directories ready."
log "  Saves:   ${SAVE_PROFILES}/"
log "  Backups: ${BACKUP_DIR}/"
log "  Logs:    ${LOG_DIR}/"

# ── Automatic Backup ────────────────────────────────────────
# Copy existing saves to backup directory before server starts.
# This protects against corruption or accidental data loss.
# Note: Windrose uses RocksDB_v2 since ~v0.10.0 (previously RocksDB).
if [ "${AUTOBACKUP}" = "true" ]; then
    # Find the active save database directory
    ROCKS_DIR=""
    if [ -d "${SAVE_PROFILES}/RocksDB_v2" ] && [ "$(ls -A "${SAVE_PROFILES}/RocksDB_v2" 2>/dev/null)" ]; then
        ROCKS_DIR="${SAVE_PROFILES}/RocksDB_v2"
    elif [ -d "${SAVE_PROFILES}/RocksDB" ] && [ "$(ls -A "${SAVE_PROFILES}/RocksDB" 2>/dev/null)" ]; then
        ROCKS_DIR="${SAVE_PROFILES}/RocksDB"
    fi

    if [ -n "${ROCKS_DIR}" ]; then
        BACKUP_NAME="backup_$(date +%Y%m%d_%H%M%S)"
        BACKUP_TARGET="${BACKUP_DIR}/${BACKUP_NAME}"
        log "Creating automatic backup: ${BACKUP_NAME}"
        mkdir -p "${BACKUP_TARGET}"
        cp -r "${ROCKS_DIR}/." "${BACKUP_TARGET}/" 2>/dev/null || true

        # Keep only the last 5 backups to save disk space
        BACKUP_COUNT=$(ls -1d "${BACKUP_DIR}"/backup_* 2>/dev/null | wc -l)
        if [ "${BACKUP_COUNT}" -gt 5 ]; then
            REMOVE_COUNT=$((BACKUP_COUNT - 5))
            ls -1d "${BACKUP_DIR}"/backup_* 2>/dev/null | head -n "${REMOVE_COUNT}" | while read -r old_backup; do
                log "Removing old backup: $(basename "${old_backup}")"
                rm -rf "${old_backup}"
            done
        fi

        log "Backup complete. ${BACKUP_COUNT} backup(s) stored."
    else
        log "No existing saves found, skipping backup."
    fi
else
    log "Automatic backup disabled (AUTOBACKUP=false)."
fi
