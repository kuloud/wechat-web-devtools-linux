#!/bin/bash
set -euo pipefail
exec bash "$(dirname "$0")/../electron-rebuild" nodegit
