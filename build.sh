#!/bin/bash

# Usage: build.sh <version> [--pgvector]
# DPG_PGVECTOR=true is equivalent to --pgvector (handy with dpg_set_version).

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

docker buildx build -f ~/docker/postgres/Dockerfile \
  --build-arg DOCKER_POSTGRES_VERSION=$version \
  --build-arg WITH_PGVECTOR=$pgvector \
  -t postgres-docker-${version}:latest .
