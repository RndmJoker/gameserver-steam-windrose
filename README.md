# Windrose Dedicated Server (Docker)

A fully dockerized Windrose dedicated server that automatically downloads,
installs, updates, and configures itself on every start. Just run it.

- Platform: **Windows (via Wine)** -- no native Linux server available
- Steam App ID: `4129620`
- Game Version: automatically updated via SteamCMD

---

## Setup Methods

There are two ways to deploy this server:

1. **[Pre-built Image (recommended)](#method-1-pre-built-image-recommended)** -- Pull the ready-to-use image and start. No build needed.
2. **[Build from Source](#method-2-build-from-source)** -- Clone the repository and build the image yourself.

---

## Requirements

| Component | Minimum | Recommended |
|-----------|---------|-------------|
| CPU | 4 cores | 8+ cores |
| RAM | 8 GB | 16 GB |
| Disk | 10 GB free | 20 GB free |
| OS | Any Linux with Docker | Debian / Ubuntu |
| Docker | Docker Engine 24+ | latest stable |
| Docker Compose | v2 (included with Docker) | latest stable |

### Install Docker (if not already installed)

```bash
curl -fsSL https://get.docker.com | sh
```

---

## Method 1: Pre-built Image (recommended)

No cloning, no building. Just create a compose file and start.

### 1. Create a directory

```bash
mkdir windrose-server && cd windrose-server
```

### 2. Create docker-compose.yml

Create a file called `docker-compose.yml` with the following content:

```yaml
services:
  windrose:
    image: rndmjoker/gameserver-steam-windrose:latest
    container_name: windrose-server
    restart: unless-stopped
    network_mode: host
    security_opt:
      - seccomp=unconfined
    mem_limit: 8g
    volumes:
      - serverdata:/home/steam/serverdata
      - serverconfig:/home/steam/serverconfig
    environment:
      - GAME_ARGS=-log -nullrhi
      - UseDirectConnection=true
      - DirectConnectionServerPort=7777
      - MaxPlayerCount=4
      - UserSelectedRegion=EU
      # Uncomment and adjust any setting you want to change.
      # All other settings use official defaults.
      #
      # ── Server Identity ────────────────────────────────────
      # - ServerName=My Windrose Server
      # - Password=
      #
      # ── World Settings ─────────────────────────────────────
      # - WorldName=The Archipelago
      # - WorldPresetType=Medium
      #
      # ── Difficulty ──────────────────────────────────────────
      # - MobHealthMultiplier=1.0
      # - MobDamageMultiplier=1.0
      # - CombatDifficulty=Normal

volumes:
  serverdata:
  serverconfig:
```

This is a minimal example with only the most important settings.
For the **complete list of all available settings**, see the
full [docker-compose.yml](docker-compose.yml) in this repository. You can use
it as a drop-in replacement -- just copy it and adjust what you need.

### 3. Start the server

```bash
docker compose up -d
```

This will:
1. Pull the image from the registry (~1.5 GB download, first time only)
2. Initialize Wine prefix with Mono and Gecko (~60 seconds, first time only)
3. Download the game server via SteamCMD (~3 GB, first time only)
4. Generate `ServerDescription.json` from your environment settings
5. Start the server via Wine

### 4. Watch the progress

```bash
docker compose logs -f
```

Wait until you see:

```
[steam-server] Server started (PID: ..., Wine)
```

That means the server process is running. The UE5 engine needs an additional
1-2 minutes to load the world. You can check the game log for full status:

```bash
docker exec windrose-server tail -5 /home/steam/serverdata/R5/Saved/Logs/R5.log
```

When you see `Host server is ready for owner to connect`, players can join.
Press `Ctrl+C` to stop watching (the server keeps running).

### Alternative: docker run (without Compose)

```bash
docker run -d \
  --name windrose-server \
  --restart unless-stopped \
  --network host \
  --security-opt seccomp=unconfined \
  --memory 8g \
  -e GAME_ARGS="-log -nullrhi" \
  -e UseDirectConnection=true \
  -e DirectConnectionServerPort=7777 \
  -e MaxPlayerCount=4 \
  -e UserSelectedRegion=EU \
  -v serverdata:/home/steam/serverdata \
  -v serverconfig:/home/steam/serverconfig \
  rndmjoker/gameserver-steam-windrose:latest
```

---

## Method 2: Build from Source

Clone the full repository and build the Docker image yourself.
This is useful if you want to modify the Dockerfile or hook scripts.

### 1. Clone the repository

```bash
git clone https://github.com/RndmJoker/gameserver-steam-windrose.git steam-windrose
cd steam-windrose
```

### 2. Create your configuration

```bash
cp .env.example .env
nano .env
```

**Important settings to change:**
- `ServerName` -- The name players see when connecting
- `MaxPlayerCount` -- Maximum concurrent players (default: 4)
- `Password` -- Leave empty for a public server, set a password for private
- `UseDirectConnection` -- Set to `true` for IP:Port connections (recommended)

Everything else works out of the box with default values.
See [.env.example](.env.example) for the full list of available settings.

### 3. Build and start

```bash
docker compose up -d --build
```

### 4. Watch the progress

```bash
docker compose logs -f
```

Wait until you see `Server started (PID: ..., Wine)` in the logs.

---

## Connecting to the Server

### Direct Connection (recommended for dedicated servers)

With `UseDirectConnection=true` (default), players connect via IP and port:

1. Launch Windrose
2. Go to **Play > Connect to Server**
3. Enter the server IP and port (e.g. `123.45.67.89:7777`)

### Invite Code (default for LAN / home hosting)

With `UseDirectConnection=false`, the server generates an invite code:

1. Check the server logs for the invite code: `docker compose logs | grep -i invite`
2. Or look in `R5/ServerDescription.json` inside the server data volume
3. Players enter the invite code in **Play > Connect to Server**

---

## Network

The server runs in **host network mode** (`network_mode: host`), which means
Docker uses the host machine's network directly. This is the recommended setup
for game servers because:

- No port mapping issues or NAT problems
- Better network performance and lower latency
- SteamCMD and Wine connect reliably

**Ports used by the server:**

| Port | Protocol | Description |
|------|----------|-------------|
| `7777` | UDP + TCP | Game port (direct connection) |

If you have a firewall **outside** of Docker (e.g. on your hosting provider),
make sure port `7777` is open for both UDP and TCP. Docker's host mode does
NOT automatically open firewall ports on external firewalls.

---

## Platform: Why Windows via Wine?

Windrose does not provide a native Linux dedicated server.
The official documentation states:

> *"Currently Windows-only, unfortunately."*

This image uses Wine 11.0 with Xvfb (virtual framebuffer) to run the server
binary (`WindroseServer-Win64-Shipping.exe`) on Linux. The UE5 bootstrapper
(`WindroseServer.exe`) does not work correctly under Wine, so we use the
Shipping binary directly. This is the same approach described in the
[official community guide](https://playwindrose.com/dedicated-server-guide/#wsg-wine)
on the Windrose documentation page.

The `-nullrhi` flag disables the render hardware interface (no GPU required),
which is standard for headless UE5 dedicated servers.

---

## Configuration

All server settings are controlled through environment variables.
There are two ways to set them:

### Option A: Directly in docker-compose.yml (recommended for Portainer)

All settings are listed in the `environment:` section of the
[docker-compose.yml](docker-compose.yml). Uncomment and change what you need.

### Option B: Via .env file (recommended for self-builds)

Edit the [.env.example](.env.example) file:

```bash
nano .env
docker compose restart
```

### How defaults work

You do **not** need to set every value. The server has built-in defaults for
ALL settings (see [hooks/defaults.sh](hooks/defaults.sh)). If a setting is not
defined, the default value is used automatically.

### Available Settings

#### Server Identity

| Variable | Default | Description |
|----------|---------|-------------|
| `ServerName` | *(empty)* | Server name shown to players |
| `MaxPlayerCount` | `4` | Maximum concurrent players |
| `Password` | *(empty)* | Server password (empty = no password) |
| `UserSelectedRegion` | `EU` | Server region (`EU`, `CIS`, `SEA`) |

#### Direct Connection

| Variable | Default | Description |
|----------|---------|-------------|
| `UseDirectConnection` | `true` | Enable IP:Port connections |
| `DirectConnectionServerAddress` | `0.0.0.0` | Bind address for connections |
| `DirectConnectionServerPort` | `7777` | Port for direct connections |
| `DirectConnectionProxyAddress` | `0.0.0.0` | Proxy bind address |

#### World Settings

| Variable | Default | Description |
|----------|---------|-------------|
| `WorldName` | `The Archipelago` | Name of the game world |
| `WorldPresetType` | `Medium` | Preset: `Easy`, `Medium`, or `Hard` |

#### Difficulty Parameters

| Variable | Default | Description |
|----------|---------|-------------|
| `MobHealthMultiplier` | `1.0` | Enemy health multiplier |
| `MobDamageMultiplier` | `1.0` | Enemy damage multiplier |
| `ShipsHealthMultiplier` | `1.0` | Ship health multiplier |
| `ShipsDamageMultiplier` | `1.0` | Ship damage multiplier |
| `BoardingDifficultyMultiplier` | `1.0` | Boarding difficulty |
| `CoopStatsCorrectionModifier` | `1.0` | Co-op stats scaling |
| `CoopShipStatsCorrectionModifier` | `0.0` | Co-op ship stats scaling |
| `CombatDifficulty` | `Normal` | Combat preset: `Easy`, `Normal`, `Hard` |
| `SharedQuests` | `true` | Share quests between players |
| `EasyExplore` | `false` | Easier exploration mode |

---

## Server Management

### View live logs

```bash
docker compose logs -f
```

### Restart (applies config changes)

```bash
docker compose restart
```

### Stop the server

```bash
docker compose down
```

### Force update the game

The game is automatically updated on every container start. To manually
trigger an update:

```bash
docker compose restart
```

### Skip the update (faster restart)

If you want to restart without checking for game updates, set the
environment variable in your `docker-compose.yml`:

```yaml
      - SKIP_STEAM_UPDATE=true
```

Then restart:

```bash
docker compose restart
```

### Rebuild the image (self-build only)

```bash
docker compose up -d --build
```

---

## Volumes

The server data is stored in Docker volumes and persists across container
restarts and rebuilds.

| Volume | Container Path | Contents |
|--------|---------------|----------|
| `serverdata` | `/home/steam/serverdata` | Game files, save games, logs, backups |
| `serverconfig` | `/home/steam/serverconfig` | Config templates |

### Important Directories inside serverdata

| Path | Contents |
|------|----------|
| `R5/ServerDescription.json` | Server config (name, password, invite code) |
| `R5/Saved/SaveProfiles/Default/RocksDB_v2/` | World saves (RocksDB database) |
| `R5/Saved/SaveProfiles/Default/RocksDB_v2_Backups/` | Game-internal automatic backups |
| `R5/Saved/Logs/` | UE5 game logs (R5.log) |
| `backups/` | Docker auto-backup snapshots (timestamped) |

### Optional: Bind-Mount Specific Directories

For direct host access to saves, logs, or backups, bind-mount them individually:

```yaml
    volumes:
      - serverdata:/home/steam/serverdata
      - serverconfig:/home/steam/serverconfig
      - ./saves:/home/steam/serverdata/R5/Saved/SaveProfiles
      - ./logs:/home/steam/serverdata/R5/Saved/Logs
      - ./backups:/home/steam/serverdata/backups
```

### Automatic Backup

The container automatically backs up world saves on every start
when `AUTOBACKUP=true` (default). Backups are timestamped and the last 5
are kept. Old backups are automatically removed.

| Variable | Default | Description |
|----------|---------|-------------|
| `AUTOBACKUP` | `true` | Auto-backup saves on container start |

Backups are stored in `/home/steam/serverdata/backups/`.

### Manual Backup

```bash
# Copy the entire Saved directory to the host
docker cp windrose-server:/home/steam/serverdata/R5/Saved ./windrose-backup-$(date +%Y%m%d)
```

---

## Troubleshooting

### First start takes a long time

This is normal. On the first start, the container must:
1. Create the Wine prefix and install Mono/Gecko (~60 seconds)
2. Download the full Windows server via SteamCMD (~3 GB)

Subsequent starts only verify the installation and start quickly.
Check the logs for progress: `docker compose logs -f`

### Server shows "healthy" but players cannot connect

1. Check the server is running: `docker ps | grep windrose`
2. Check the game port is listening: `ss -tulnp | grep 7777`
3. Make sure port `7777` (UDP + TCP) is open in your hosting provider's firewall
4. Verify `UseDirectConnection=true` is set in your environment

### SteamCMD shows "Retrying..." for a long time

Make sure `network_mode: host` is set in your `docker-compose.yml`.
Docker's default bridge networking can break SteamCMD's WebSocket
connections.

### View crash logs

```bash
docker logs windrose-server 2>&1 | tail -50
```

Game-specific UE5 logs are inside the container:

```bash
docker exec windrose-server cat /home/steam/serverdata/R5/Saved/Logs/R5.log
```

---

## Architecture

This server is built on the [steam-server-base](https://github.com/rndmjoker/gameserver-steam-basic)
framework which provides:

- Automatic SteamCMD game updates on every container start
- Hook-based entrypoint for game-specific logic
- Wine 11.0 + Xvfb for Windows server support
- Silent Wine Mono/Gecko installation (no GUI dialogs)
- Intelligent healthcheck (detects update vs. running phase)
- Timestamped log output with progress indicators
- SteamCMD retry logic (3 attempts with auto-recovery)

### How the config system works

1. [hooks/defaults.sh](hooks/defaults.sh) sets defaults for ALL parameters
2. Your environment variables override only the settings you change
3. [hooks/post-config.sh](hooks/post-config.sh) generates `R5/ServerDescription.json` from environment variables
4. PersistentServerId and InviteCode are preserved across restarts

---

## License

MIT
