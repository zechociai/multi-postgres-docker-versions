#!/bin/bash

exec "$(dirname "$0")/../run.sh" createuser -i "$@"
