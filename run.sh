#!/bin/bash

command=$1
interactive_mode_flag=$2
shift 2

container_name="postgres-docker-$DOCKER_POSTGRES_VERSION-$DOCKER_POSTGRES_PORT"
container_id=$(docker ps -qf "name=^$container_name\$")

if [ -z "$container_id" ]; then
  echo "Container $container_name is not running (check DOCKER_POSTGRES_VERSION/DOCKER_POSTGRES_PORT or run dpg_start)" >&2
  exit 1
fi

# docker exec -t fails when stdin is not a terminal (pipes, redirects such as psql < file.sql),
# and when stdout is not one it would write CRLF line endings and mix stderr into the output
# (psql -c '...' > out.csv).
if [ ! -t 0 ] || [ ! -t 1 ]; then
  interactive_mode_flag="${interactive_mode_flag//t/}"
fi

# Forward libpq variables set in the calling shell. "-e VAR" (without a value) makes docker
# read it from this process, so the password never shows up in the command line / ps.
env_flags=()
for var in PGPASSWORD PGSSLMODE; do
  if [ -n "${!var+x}" ]; then
    env_flags+=(-e "$var")
  fi
done

exec docker exec "${env_flags[@]}" $interactive_mode_flag "$container_id" "$command" "$@"
