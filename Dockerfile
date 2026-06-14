# Scion Claude + Elixir 1.20 + Postgres + SQLite + Redis
# Full Elixir development environment for AI agents
#
# Includes:
#   - Everything from scion-claude (Claude Code, Go, Python, Node, Git, gcloud)
#   - Elixir 1.20.0 + Erlang/OTP 27 via mise
#   - PostgreSQL 15 (on-demand start)
#   - SQLite3
#   - Redis (on-demand start)
#   - Hex, Rebar pre-installed
#   - pgcli for interactive Postgres

ARG BASE_IMAGE=ghcr.io/googlecloudplatform/scion-claude:latest
FROM ${BASE_IMAGE}

USER root

# Install Postgres, SQLite, Redis, and dev utilities
RUN apt-get update && apt-get install -y --no-install-recommends \
    postgresql \
    postgresql-client \
    libsqlite3-dev \
    sqlite3 \
    redis-server \
    redis-tools \
    inotify-tools \
    && rm -rf /var/lib/apt/lists/*

# Configure Postgres for local dev (trust auth, no password needed)
RUN sed -i 's/peer/trust/g' /etc/postgresql/*/main/pg_hba.conf 2>/dev/null || true \
    && sed -i 's/scram-sha-256/trust/g' /etc/postgresql/*/main/pg_hba.conf 2>/dev/null || true

# Allow scion user to manage services without password
RUN echo "scion ALL=(ALL) NOPASSWD: /usr/bin/pg_ctlcluster, /usr/bin/redis-server, /usr/sbin/service" \
    >> /etc/sudoers.d/scion-services \
    && chmod 0440 /etc/sudoers.d/scion-services

# Install Elixir 1.20 + Erlang/OTP 27 via mise
USER scion

RUN curl -sSf https://mise.run | sh \
    && export PATH="$HOME/.local/bin:$PATH" \
    && mise use --global erlang@27.2 \
    && mise use --global elixir@1.20.0

# Add mise shims to PATH permanently
ENV PATH="/home/scion/.local/share/mise/shims:/home/scion/.local/bin:${PATH}"

# Install Hex and Rebar
RUN mix local.hex --force \
    && mix local.rebar --force

# Convenience scripts
USER root

RUN printf '#!/bin/bash\nsudo pg_ctlcluster 15 main start 2>/dev/null\nsudo redis-server --daemonize yes --loglevel warning 2>/dev/null\necho "Services: PostgreSQL (5432), Redis (6379)"\n' \
    > /usr/local/bin/start-services.sh \
    && chmod +x /usr/local/bin/start-services.sh

RUN printf '#!/bin/bash\nset -e\nstart-services.sh\nif [ -f "mix.exs" ]; then\n  mix deps.get\n  mix ecto.create 2>/dev/null || true\n  mix ecto.migrate 2>/dev/null || true\n  MIX_ENV=test mix ecto.create 2>/dev/null || true\n  MIX_ENV=test mix ecto.migrate 2>/dev/null || true\n  echo "Project ready!"\nelse\n  echo "No mix.exs found"\nfi\n' \
    > /usr/local/bin/setup-elixir-project.sh \
    && chmod +x /usr/local/bin/setup-elixir-project.sh

USER scion
WORKDIR /workspace

LABEL org.opencontainers.image.description="Scion Claude + Elixir 1.20 + PostgreSQL 15 + SQLite3 + Redis"
