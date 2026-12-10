#!/bin/bash

. "$(dirname "$0")/load_config.sh"

docker ps --filter="name=^postgres-docker-"