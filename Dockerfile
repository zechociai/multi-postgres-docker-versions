ARG DOCKER_POSTGRES_VERSION=17

FROM postgres:${DOCKER_POSTGRES_VERSION}-alpine

# Optional pgvector, off by default. Enable with: dpg_build <version> --pgvector
ARG WITH_PGVECTOR=false
ARG PGVECTOR_VERSION=v0.8.2

# clang/llvm must match the LLVM major version the base image's Postgres was built with
# (it changes with the Alpine release), so it is read from pg_config instead of hardcoded.
RUN set -eux; \
    if [ "${WITH_PGVECTOR}" = "true" ]; then \
      llvm_major="$(pg_config --configure | sed -n 's|.*llvm\([0-9][0-9]*\)/bin/llvm-config.*|\1|p')"; \
      llvm_pkgs=""; \
      if [ -n "${llvm_major}" ]; then llvm_pkgs="clang${llvm_major} llvm${llvm_major}"; fi; \
      apk add --no-cache --virtual .build-deps build-base git ca-certificates ${llvm_pkgs}; \
      git clone --depth 1 --branch "${PGVECTOR_VERSION}" https://github.com/pgvector/pgvector.git /tmp/pgvector; \
      make -C /tmp/pgvector; \
      make -C /tmp/pgvector install; \
      rm -rf /tmp/pgvector; \
      apk del .build-deps; \
    fi

# Add extra config here
# Copy in the load-extensions script
# COPY load_extensions.sh /docker-entrypoint-initdb.d/
# COPY startup.sql /docker-entrypoint-initdb.d/
