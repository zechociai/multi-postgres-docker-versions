#!/bin/bash

. "$(dirname "$0")/load_config.sh"

VERSION=$1
PORT=$2

if [ -z "$PORT" ]; then
  PORT="5432"
fi

container_id=$(docker ps -aqf "name=^postgres-docker-$VERSION-$PORT\$")

if [ -n "$container_id" ]; then
  docker rm -f "$container_id"
fi
