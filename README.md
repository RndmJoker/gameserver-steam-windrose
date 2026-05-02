# Windrose Dedicated Server (Docker)

A fully dockerized Windrose dedicated server that automatically downloads,
installs, updates, and configures itself on every start. Just run it.

- Platform: **Windows (via Wine)**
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
    image: ghcr.io/rndmjoker/gameserver-steam-windrose:latest
    container_name: windrose-server
    restart: unless-stopped
    network_mode: host
    mem_limit: 8g
    volumes:
      - serverdata:/home/steam/serverdata
      - serverconfig:/home/steam/serverconfig
    environment:
      - UseDirectConnection=true
      - DirectConnectionServerPort=7777
      - MaxPlayerCount=4
      - UserSelectedRegion=EU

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
1. Pull the image from the registry (first time only)
2. Download the game server via SteamCMD with Wine (first time only)
3. Generate `ServerDescription.json` from your environment settings
4. Start the server via Wine

### 4. Watch the progress

```bash
docker compose logs -f
```

Press `Ctrl+C` to stop watching (the server keeps running).

### Alternative: docker run (without Compose)

```bash
docker run -d \
  --name windrose-server \
  --restart unless-stopped \
  --network host \
  --memory 8g \
  -e UseDirectConnection=true \
  -e DirectConnectionServerPort=7777 \
  -e MaxPlayerCount=4 \
  -v serverdata:/home/steam/serverdata \
  -v serverconfig:/home/steam/serverconfig \
  ghcr.io/rndmjoker/gameserver-steam-windrose:latest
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

See [.env.example](.env.example) for the full list of available settings.

### 3. Build and start

```bash
docker compose up -d --build
```

### 4. Watch the progress

```bash
docker compose logs -f
```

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
2. Or look in `ServerDescription.json` inside the server data volume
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
make sure port `7777` is open for both UDP and TCP.

---

## Platform: Why Windows via Wine?

Windrose does not provide a native Linux dedicated server.
The official documentation states:

> *"Currently Windows-only, unfortunately."*

This image uses Wine 11.0 with Xvfb (virtual framebuffer) to run
`WindroseServer.exe` on Linux. This is the same approach described in the
[official community guide](https://playwindrose.com/dedicated-server-guide/#wsg-wine)
on the Windrose documentation page.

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

---

## Volumes

The server data is stored in Docker volumes and persists across container
restarts and rebuilds.

| Volume | Container Path | Contents |
|--------|---------------|----------|
| `serverdata` | `/home/steam/serverdata` | Game files, save games, SteamCMD data |
| `serverconfig` | `/home/steam/serverconfig` | Config templates and generated configs |

### Save Game Location

World saves are stored inside the server data volume at:

```
R5/Saved/SaveProfiles/Default/RocksDB/<build_version>/Worlds/<WorldIslandId>/
```

---

## Known Issues

- **First start takes longer**: Wine prefix initialization + SteamCMD downloading
  the full Windows game server takes 5-10 minutes depending on bandwidth
- **SteamCMD retry**: The first SteamCMD run may fail with a configuration error.
  This is handled automatically with a 3-attempt retry loop

---

## Architecture

This server is built on the [steam-server-base](https://github.com/rndmjoker/gameserver-steam-basic)
framework which provides:

- Automatic SteamCMD game updates on every container start
- Hook-based entrypoint for game-specific logic
- Wine 11.0 + Xvfb for Windows server support
- Intelligent healthcheck (detects update vs. running phase)
- Timestamped log output
- SteamCMD retry logic (3 attempts with auto-recovery)

---

## License

MIT
