#!/bin/bash

. "$(dirname "$0")/load_config.sh"

docker image ls "postgres-docker-*"