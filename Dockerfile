# Scion Claude + Elixir 1.17 + Postgres + SQLite + Redis
# Full Elixir development environment for AI agents

ARG BASE_IMAGE=ghcr.io/zeroasterisk/scion-claude:latest
FROM ${BASE_IMAGE}

USER root

# Install Erlang build dependencies + databases + dev tools
RUN apt-get update && apt-get install -y --no-install-recommends \
    autoconf \
    libssl-dev \
    libncurses5-dev \
    libwxgtk3.2-dev \
    libgl1-mesa-dev \
    libglu1-mesa-dev \
    libpng-dev \
    libssh-dev \
    unixodbc-dev \
    xsltproc \
    fop \
    postgresql \
    postgresql-client \
    libsqlite3-dev \
    sqlite3 \
    redis-server \
    redis-tools \
    inotify-tools \
    && rm -rf /var/lib/apt/lists/*

# Configure Postgres for local dev (trust auth)
RUN sed -i 's/peer/trust/g' /etc/postgresql/*/main/pg_hba.conf 2>/dev/null || true \
    && sed -i 's/scram-sha-256/trust/g' /etc/postgresql/*/main/pg_hba.conf 2>/dev/null || true

# Allow scion user to manage services
RUN echo "scion ALL=(ALL) NOPASSWD: /usr/bin/pg_ctlcluster, /usr/bin/redis-server, /usr/sbin/service" \
    >> /etc/sudoers.d/scion-services \
    && chmod 0440 /etc/sudoers.d/scion-services

# Install Elixir + Erlang via mise (build deps now available)
USER scion

RUN curl -sSf https://mise.run | sh \
    && export PATH="$HOME/.local/bin:$PATH" \
    && mise use --global erlang@27.2 \
    && mise use --global elixir@1.17.3

ENV PATH="/home/scion/.local/share/mise/shims:/home/scion/.local/bin:${PATH}"

RUN mix local.hex --force && mix local.rebar --force

# Convenience scripts
USER root
RUN printf '#!/bin/bash\nsudo pg_ctlcluster 15 main start 2>/dev/null\nsudo redis-server --daemonize yes --loglevel warning 2>/dev/null\necho "Services: PostgreSQL (5432), Redis (6379)"\n' \
    > /usr/local/bin/start-services.sh && chmod +x /usr/local/bin/start-services.sh

RUN printf '#!/bin/bash\nset -e\nstart-services.sh\nif [ -f "mix.exs" ]; then\n  mix deps.get\n  mix ecto.create 2>/dev/null || true\n  mix ecto.migrate 2>/dev/null || true\n  MIX_ENV=test mix ecto.create 2>/dev/null || true\n  MIX_ENV=test mix ecto.migrate 2>/dev/null || true\n  echo "Project ready!"\nelse\n  echo "No mix.exs found"\nfi\n' \
    > /usr/local/bin/setup-elixir-project.sh && chmod +x /usr/local/bin/setup-elixir-project.sh

USER scion
WORKDIR /workspace
LABEL org.opencontainers.image.description="Scion Claude + Elixir 1.17 + Erlang/OTP 27 + PostgreSQL + SQLite + Redis"
