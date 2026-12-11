#!/bin/bash

. "$(dirname "$0")/load_config.sh"

# Usage: build.sh <version> [--pgvector] [--no-postgis]
# DPG_PGVECTOR=true (env or dpg.conf) is equivalent to --pgvector.
# DPG_POSTGIS=false (env or dpg.conf) is equivalent to --no-postgis.

version=$1
shift

pgvector="${DPG_PGVECTOR:-false}"
postgis="${DPG_POSTGIS:-true}"

for arg in "$@"; do
  case "$arg" in
    --pgvector) pgvector=true ;;
    --no-postgis) postgis=false ;;
    *)
      echo "Unknown option: $arg (supported: --pgvector, --no-postgis)" >&2
      exit 1
      ;;
  esac
done

docker buildx build -f "$DPG_HOME/Dockerfile" \
  --build-arg "DOCKER_POSTGRES_VERSION=$version" \
  --build-arg "WITH_PGVECTOR=$pgvector" \
  --build-arg "WITH_POSTGIS=$postgis" \
  -t "postgres-docker-${version}:latest" "$DPG_HOME"
