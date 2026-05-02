# ============================================================
# Windrose Dedicated Server
# Built on steam-server-base (Wine 11.0 + SteamCMD)
# ============================================================

FROM steam-server-base:wine-11.0

# ── Game Configuration ──────────────────────────────────────
ENV STEAM_APP_ID=4129620 \
    STEAM_PLATFORM=windows \
    GAME_BINARY="R5/Binaries/Win64/WindroseServer-Win64-Shipping.exe" \
    GAME_PORT=7777

# ── Game Arguments (override via docker-compose or .env) ────
ENV GAME_ARGS=""

# ── Install game-specific hooks ─────────────────────────────
COPY hooks/ /opt/game-hooks/
RUN chmod +x /opt/game-hooks/*.sh 2>/dev/null || true

# ── Config templates ────────────────────────────────────────
COPY config/ /home/steam/serverconfig/

# ── Expose ports ────────────────────────────────────────────
EXPOSE 7777/udp
EXPOSE 7777/tcp
