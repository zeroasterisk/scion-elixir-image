# Scion Claude + Elixir + Postgres image
# Extends the standard scion-claude image with Elixir dev tooling

ARG BASE_IMAGE=ghcr.io/zeroasterisk/scion-claude:latest
FROM ${BASE_IMAGE}

USER root

# Install Postgres
RUN apt-get update && apt-get install -y --no-install-recommends \
    postgresql \
    postgresql-client \
    && rm -rf /var/lib/apt/lists/* \
    && pg_lsclusters || true

# Install Erlang and Elixir via mise (version manager)
USER scion
RUN curl -sSf https://mise.run | sh \
    && export PATH="$HOME/.local/bin:$PATH" \
    && mise install elixir@1.17.3 \
    && mise install erlang@27.2 2>/dev/null || true

# Add mise and Elixir to PATH
ENV PATH="/home/scion/.local/bin:/home/scion/.local/share/mise/installs/elixir/1.17.3/bin:${PATH}"

# Install Hex and Rebar
RUN mix local.hex --force && mix local.rebar --force

# Configure Postgres to allow local connections without password
USER root
RUN sed -i 's/peer/trust/g' /etc/postgresql/15/main/pg_hba.conf 2>/dev/null || true \
    && sed -i 's/scram-sha-256/trust/g' /etc/postgresql/15/main/pg_hba.conf 2>/dev/null || true

# Add a startup script that starts Postgres
RUN echo '#!/bin/bash\nsudo pg_ctlcluster 15 main start 2>/dev/null || true' > /usr/local/bin/start-postgres.sh \
    && chmod +x /usr/local/bin/start-postgres.sh

# Allow scion user to start Postgres without password
RUN echo "scion ALL=(ALL) NOPASSWD: /usr/bin/pg_ctlcluster" >> /etc/sudoers.d/scion-postgres

USER scion
WORKDIR /workspace

LABEL org.opencontainers.image.description="Scion Claude agent with Elixir 1.17 + PostgreSQL 15"
