# Scion Claude + Elixir 1.17 + Postgres + SQLite + Redis
# Full Elixir development environment for AI agents
#
# Elixir install strategy (proven in zeroasterisk/agentainer):
#   - Erlang/OTP 25 from Debian apt (bookworm ships 25.x)
#   - Elixir 1.17.3 from OFFICIAL PRECOMPILED release (elixir-otp-25.zip)
#   - No source compilation needed — fast builds

ARG BASE_IMAGE=ghcr.io/zeroasterisk/scion-claude:latest
FROM ${BASE_IMAGE}

USER root

ARG ELIXIR_VERSION=1.17.3
ARG ELIXIR_OTP=25
ARG ELIXIR_ZIP_SHA256=3fd0f58730f848b5650be2ef7c892b76c74324b8537181778117c43306a6e5f7

# Install Erlang (apt), databases, and dev tools
RUN apt-get update && apt-get install -y --no-install-recommends \
    erlang \
    erlang-xmerl \
    unzip \
    postgresql \
    postgresql-client \
    libsqlite3-dev \
    sqlite3 \
    redis-server \
    redis-tools \
    inotify-tools \
    && rm -rf /var/lib/apt/lists/*

# Install precompiled Elixir (OTP-matched), checksum-verified
RUN set -eux; \
    url="https://github.com/elixir-lang/elixir/releases/download/v${ELIXIR_VERSION}/elixir-otp-${ELIXIR_OTP}.zip"; \
    curl -fsSL -o /tmp/elixir.zip "$url"; \
    echo "${ELIXIR_ZIP_SHA256}  /tmp/elixir.zip" | sha256sum -c -; \
    mkdir -p /usr/local/elixir; \
    unzip -q /tmp/elixir.zip -d /usr/local/elixir; \
    rm /tmp/elixir.zip; \
    ln -sf /usr/local/elixir/bin/elixir   /usr/local/bin/elixir; \
    ln -sf /usr/local/elixir/bin/elixirc  /usr/local/bin/elixirc; \
    ln -sf /usr/local/elixir/bin/iex      /usr/local/bin/iex; \
    ln -sf /usr/local/elixir/bin/mix      /usr/local/bin/mix

# Configure Postgres for local dev (trust auth)
RUN sed -i 's/peer/trust/g' /etc/postgresql/*/main/pg_hba.conf 2>/dev/null || true \
    && sed -i 's/scram-sha-256/trust/g' /etc/postgresql/*/main/pg_hba.conf 2>/dev/null || true

# Allow scion user to manage services
RUN echo "scion ALL=(ALL) NOPASSWD: /usr/bin/pg_ctlcluster, /usr/bin/redis-server, /usr/sbin/service" \
    >> /etc/sudoers.d/scion-services \
    && chmod 0440 /etc/sudoers.d/scion-services

# Install Hex and Rebar as scion user
USER scion
RUN mix local.hex --force && mix local.rebar --force

# Convenience scripts
USER root
RUN printf '#!/bin/bash\nsudo pg_ctlcluster 15 main start 2>/dev/null\nsudo redis-server --daemonize yes --loglevel warning 2>/dev/null\necho "Services: PostgreSQL (5432), Redis (6379)"\n' \
    > /usr/local/bin/start-services.sh && chmod +x /usr/local/bin/start-services.sh

RUN printf '#!/bin/bash\nset -e\nstart-services.sh\nif [ -f "mix.exs" ]; then\n  mix deps.get\n  mix ecto.create 2>/dev/null || true\n  mix ecto.migrate 2>/dev/null || true\n  MIX_ENV=test mix ecto.create 2>/dev/null || true\n  MIX_ENV=test mix ecto.migrate 2>/dev/null || true\n  echo "Project ready!"\nelse\n  echo "No mix.exs found"\nfi\n' \
    > /usr/local/bin/setup-elixir-project.sh && chmod +x /usr/local/bin/setup-elixir-project.sh

USER scion
WORKDIR /workspace
LABEL org.opencontainers.image.description="Scion Claude + Elixir 1.17 + Erlang/OTP 25 + PostgreSQL + SQLite + Redis"
