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

# PostGIS, on by default. Disable with: dpg_build <version> --no-postgis
# Compiled against the image's own Postgres (the apk "postgis" package targets Alpine's
# postgresql packages, not /usr/local); GEOS/PROJ/json-c/protobuf-c come from apk.
# Raster (GDAL) is left out: it would add hundreds of MB for postgis_raster, which nobody uses here.
# DOCKER_PG_LLVM_DEPS is set by the official alpine image to the clang/llvm its Postgres was built with.
ARG WITH_POSTGIS=true
ARG POSTGIS_VERSION=3.6.4

RUN set -eux; \
    if [ "${WITH_POSTGIS}" = "true" ]; then \
      apk add --no-cache --virtual .postgis-build-deps \
        build-base ca-certificates curl file perl \
        geos-dev proj-dev proj-util json-c-dev protobuf-c-dev libxml2-dev \
        ${DOCKER_PG_LLVM_DEPS}; \
      mkdir -p /usr/src/postgis; \
      curl -fsSL "https://download.osgeo.org/postgis/source/postgis-${POSTGIS_VERSION}.tar.gz" \
        | tar -xz -C /usr/src/postgis --strip-components 1; \
      cd /usr/src/postgis; \
      ./configure --without-raster --without-address-standardizer --without-gui; \
      make -j"$(nproc)"; \
      make install; \
      cd /; \
      rm -rf /usr/src/postgis; \
      apk add --no-cache --virtual .postgis-run-deps geos proj json-c protobuf-c libxml2 libstdc++; \
      apk del .postgis-build-deps; \
    fi

# Add extra config here
# Copy in the load-extensions script
# COPY load_extensions.sh /docker-entrypoint-initdb.d/
# COPY startup.sql /docker-entrypoint-initdb.d/
