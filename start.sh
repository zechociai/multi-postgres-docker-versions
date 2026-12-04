#!/bin/bash

. "$(dirname "$0")/load_config.sh"

port="5432"
# -e PGPASSWORD=""
env_vars=$@

if [ ! -z $DOCKER_POSTGRES_PORT ]; then
  port="$DOCKER_POSTGRES_PORT"
fi

case "$DPG_DATA_MODE" in
  volume)
    data_source="postgres-docker-$DOCKER_POSTGRES_VERSION-$port-data"
    docker volume create "$data_source"
    ;;
  bind)
    # docker run -v creates the folder if it does not exist
    data_source="$DPG_DATA_DIR/postgres-$DOCKER_POSTGRES_VERSION-$port"
    ;;
  *)
    echo "Invalid DPG_DATA_MODE='$DPG_DATA_MODE' (use 'volume' or 'bind')" >&2
    exit 1
    ;;
esac

docker run \
  --shm-size 1gb \
  -e "POSTGRES_USER=postgres" \
  -e "POSTGRES_PASSWORD=root" \
  -e "POSTGRES_HOST_AUTH_METHOD=trust" \
  $env_vars \
  -p $port:$port \
  -d \
  --restart "${DPG_RESTART_POLICY:-no}" \
  -v "$DPG_DUMPS_DIR:$DPG_DUMPS_DIR" \
  -v "$data_source:/var/lib/postgresql/data" \
  --name postgres-docker-$DOCKER_POSTGRES_VERSION-$port \
  postgres-docker-$DOCKER_POSTGRES_VERSION -p $port
