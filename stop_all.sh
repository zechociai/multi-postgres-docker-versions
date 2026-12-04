#!/bin/bash

. "$(dirname "$0")/load_config.sh"

container_id=$(docker ps -aqf "name=postgres-docker-*")

if [ -n "$container_id" ]; then
  docker rm -f $container_id
fi
