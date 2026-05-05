#!/bin/bash
# ============================================================
# Windrose – defaults hook
# Defines safe default values for ALL game-specific settings.
#
# This file is sourced by pre-setup.sh before config generation.
# Use the pattern:  : "${VAR:=default}"
# This sets the variable only if it is unset or empty.
#
# Official docs: https://playwindrose.com/dedicated-server-guide/
# ============================================================

# ── Docker Infrastructure ───────────────────────────────────
: "${GAME_PORT:=7777}"

# ── ServerDescription.json Settings ─────────────────────────
: "${ServerName:=}"
: "${MaxPlayerCount:=4}"
: "${IsPasswordProtected:=false}"
: "${Password:=}"
: "${UserSelectedRegion:=EU}"
: "${UseDirectConnection:=true}"
: "${DirectConnectionServerAddress:=0.0.0.0}"
: "${DirectConnectionServerPort:=7777}"
: "${DirectConnectionProxyAddress:=0.0.0.0}"

# ── WorldDescription.json Settings ──────────────────────────
: "${WorldName:=The Archipelago}"
: "${WorldPresetType:=Medium}"

# ── World Difficulty Parameters ─────────────────────────────
: "${MobHealthMultiplier:=1.0}"
: "${MobDamageMultiplier:=1.0}"
: "${ShipsHealthMultiplier:=1.0}"
: "${ShipsDamageMultiplier:=1.0}"
: "${BoardingDifficultyMultiplier:=1.0}"
: "${CoopStatsCorrectionModifier:=1.0}"
: "${CoopShipStatsCorrectionModifier:=0.0}"
: "${CombatDifficulty:=Normal}"
: "${SharedQuests:=true}"
: "${EasyExplore:=false}"

# ── Backup ──────────────────────────────────────────────────
# Automatically backup saves on container start (keeps last 5)
: "${AUTOBACKUP:=true}"
