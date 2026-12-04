#!/bin/bash

command=$1
interactive_mode_flag=$2
shift
shift
params=$@

container_id=$(docker ps -aqf "name=postgres-docker-$DOCKER_POSTGRES_VERSION-$DOCKER_POSTGRES_PORT")

# Forward libpq variables set in the calling shell. "-e VAR" (without a value) makes docker
# read it from this process, so the password never shows up in the command line / ps.
env_flags=""
for var in PGPASSWORD PGSSLMODE; do
  if [ -n "${!var+x}" ]; then
    env_flags="$env_flags -e $var"
  fi
done

docker exec $env_flags $interactive_mode_flag $container_id $command $params
