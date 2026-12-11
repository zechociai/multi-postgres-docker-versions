#!/bin/bash

. "$(dirname "$0")/load_config.sh"

port="5432"

if [ -n "$DOCKER_POSTGRES_PORT" ]; then
  port="$DOCKER_POSTGRES_PORT"
fi

container_name="postgres-docker-$DOCKER_POSTGRES_VERSION-$port"
image_name="postgres-docker-$DOCKER_POSTGRES_VERSION"

# An existing container keeps the image it was created from, so a later dpg_build does not reach it.
warn_if_outdated() {
  local container_image latest_image
  container_image=$(docker inspect -f '{{.Image}}' "$container_name" 2>/dev/null)
  latest_image=$(docker image inspect -f '{{.Id}}' "$image_name" 2>/dev/null)
  if [ -n "$latest_image" ] && [ "$container_image" != "$latest_image" ]; then
    echo "$container_name uses an older $image_name image; dpg_stop and dpg_start again to use the latest build (data is kept)" >&2
  fi
}

case "$(docker inspect -f '{{.State.Status}}' "$container_name" 2>/dev/null)" in
  "") ;;
  running)
    echo "$container_name is already running"
    warn_if_outdated
    exit 0
    ;;
  created)
    # Left behind by a docker run that failed before starting (e.g. port already allocated)
    docker rm "$container_name" >/dev/null
    ;;
  *)
    if [ $# -gt 0 ]; then
      echo "Starting the existing $container_name; ignoring: $* (dpg_stop and dpg_start again to apply them)" >&2
    fi
    warn_if_outdated
    docker start "$container_name"
    exit $?
    ;;
esac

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

# Postgres 18+ images keep PGDATA in /var/lib/postgresql/<major>/docker and refuse to start
# with a mount at the old /var/lib/postgresql/data.
data_target="/var/lib/postgresql/data"
major="${DOCKER_POSTGRES_VERSION%%[!0-9]*}"
if [ -n "$major" ] && [ "$major" -ge 18 ]; then
  data_target="/var/lib/postgresql"
fi

# When docker run fails after creating the container (e.g. port already allocated) it leaves it
# in the "created" state, and dpg_set_version would then skip it forever.
docker run \
  --shm-size 1gb \
  -e "POSTGRES_USER=postgres" \
  -e "POSTGRES_PASSWORD=root" \
  -e "POSTGRES_HOST_AUTH_METHOD=trust" \
  "$@" \
  -p "$DPG_BIND_ADDRESS:$port:5432" \
  -d \
  --restart "${DPG_RESTART_POLICY:-no}" \
  -v "$DPG_DUMPS_DIR:$DPG_DUMPS_DIR" \
  -v "$data_source:$data_target" \
  --name "$container_name" \
  "$image_name" \
  || {
    status=$?
    if [ "$(docker inspect -f '{{.State.Status}}' "$container_name" 2>/dev/null)" = "created" ]; then
      docker rm "$container_name" >/dev/null
    fi
    exit $status
  }
