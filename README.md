# scion-elixir-image

Scion Claude container image extended with Elixir 1.17 + PostgreSQL 15.

## What's included

- Everything from `scion-claude` (Claude Code, Go, Python, Node, Git, gcloud)
- Elixir 1.17.3 via mise
- PostgreSQL 15 (starts on demand via `start-postgres.sh`)
- Hex + Rebar pre-installed

## Usage with Scion

Set the image in your template's harness-config:

```yaml
image: ghcr.io/zeroasterisk/scion-elixir-image:latest
```

Or use the `elixir-dev` template which references this image.

## Building locally

```bash
docker build -t scion-elixir --build-arg BASE_IMAGE=ghcr.io/googlecloudplatform/scion-claude:latest .
```
