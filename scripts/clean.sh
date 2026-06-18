#!/bin/bash
# =============================================================================
# File: clean.sh
# Project: SerpentASM
# Description: Cleans temporary build objects and executables on Unix-like shells.
# =============================================================================

SCRIPT_DIR="$(dirname "$0")"
ROOT_DIR="$SCRIPT_DIR/.."

echo "[SerpentASM] Cleaning build directories and target binaries..."

rm -rf "$ROOT_DIR/build"
rm -f "$ROOT_DIR/SerpentASM.exe"

echo "[SerpentASM] Cleanup completed successfully."
exit 0
