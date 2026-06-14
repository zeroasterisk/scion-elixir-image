# scion-elixir-image

> **⚠️ Personal Hobby Project** — This is an independent, personal project by [Alan Blount](https://github.com/zeroasterisk). It is **not affiliated with, endorsed by, or supported by any employer, company, or organization**. No warranty; use at your own risk.


Scion Claude container image extended with a full Elixir development environment.

## What's included

| Tool | Version | Notes |
|------|---------|-------|
| Elixir | 1.20.0 | Gradual typing, via mise |
| Erlang/OTP | 27 | Via mise |
| PostgreSQL | 15 | On-demand: `start-services.sh` |
| SQLite3 | system | With dev headers |
| Redis | system | On-demand: `start-services.sh` |
| Hex + Rebar | latest | Pre-installed |
| pgcli | latest | Better Postgres CLI |
| inotify-tools | system | For Phoenix live reload |

Plus everything from `scion-claude`: Claude Code, Go, Python, Node, Git, gcloud.

## Quick start

```bash
# Start databases
start-services.sh

# Setup an Elixir project
cd /workspace/my-project
setup-elixir-project.sh   # deps.get + ecto.create + ecto.migrate
```

## Usage with Scion

```bash
scion start my-agent --type elixir-dev "Work on the project"
```

## Building

```bash
docker build -t scion-elixir \
  --build-arg BASE_IMAGE=ghcr.io/googlecloudplatform/scion-claude:latest .
```
