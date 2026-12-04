#!/bin/bash
# Source this file to load the configuration:
#   dpg.conf.template  versioned defaults
#   dpg.conf           this machine's copy (git-ignored), created from the template on first run
# Precedence (highest first): DPG_* exported in the environment > dpg.conf > dpg.conf.template.

DPG_HOME="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

if [ ! -f "$DPG_HOME/dpg.conf" ]; then
  if cp "$DPG_HOME/dpg.conf.template" "$DPG_HOME/dpg.conf"; then
    echo "Created $DPG_HOME/dpg.conf from dpg.conf.template (edit it to customize this machine)." >&2
  fi
fi

_dpg_env=$(export -p | grep '^declare -x DPG_')

. "$DPG_HOME/dpg.conf.template"
if [ -f "$DPG_HOME/dpg.conf" ]; then
  . "$DPG_HOME/dpg.conf"
fi

eval "$_dpg_env"
unset _dpg_env
