#!/bin/bash

. "$(dirname "$0")/load_config.sh"

# Usage: build.sh <version> [--pgvector]
# DPG_PGVECTOR=true (env or dpg.conf) is equivalent to --pgvector.

version=$1
shift

pgvector="${DPG_PGVECTOR:-false}"

for arg in "$@"; do
  case "$arg" in
    --pgvector) pgvector=true ;;
    *)
      echo "Unknown option: $arg (supported: --pgvector)" >&2
      exit 1
      ;;
  esac
done

docker buildx build -f "$DPG_HOME/Dockerfile" \
  --build-arg "DOCKER_POSTGRES_VERSION=$version" \
  --build-arg "WITH_PGVECTOR=$pgvector" \
  -t "postgres-docker-${version}:latest" "$DPG_HOME"
