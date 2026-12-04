#!/bin/bash
# Source this file to load dpg.conf (and dpg.local.conf, if present).
# DPG_* variables already exported in the environment win over both files.

DPG_HOME="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

_dpg_env=$(export -p | grep '^declare -x DPG_')

. "$DPG_HOME/dpg.conf"
if [ -f "$DPG_HOME/dpg.local.conf" ]; then
  . "$DPG_HOME/dpg.local.conf"
fi

eval "$_dpg_env"
unset _dpg_env
