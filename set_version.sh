#!/bin/bash

VERSION=$1
PORT=$2

if [ -z "$PORT" ]; then
  PORT="5432"
fi

container_id=$(docker ps -aqf "name=^postgres-docker-$VERSION-$PORT\$")

export DOCKER_POSTGRES_VERSION=$VERSION DOCKER_POSTGRES_PORT=$PORT

echo "$container_id"

# Only builds when the container does not exist yet. Otherwise dpg_start starts it if it is
# stopped and warns when it is on an older image than the latest dpg_build.
# This file is sourced, so return (not exit) when the build fails instead of starting an old image.
if [ -z "$container_id"  ]; then
  dpg_build "$VERSION" || return
fi
dpg_start "${@:3}"
