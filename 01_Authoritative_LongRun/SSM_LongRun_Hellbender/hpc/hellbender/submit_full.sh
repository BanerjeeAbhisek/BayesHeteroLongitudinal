#!/bin/bash
set -euo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
echo "This separate fork uses submit_longrun.sh (160 simulations + 16 real chains)."
exec bash "${HERE}/submit_longrun.sh"

