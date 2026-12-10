#!/bin/bash

exec "$(dirname "$0")/../run.sh" dropdb -i "$@"
