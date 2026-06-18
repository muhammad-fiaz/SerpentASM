#!/bin/bash
# =============================================================================
# File: build.sh
# Project: SerpentASM
# Description: Build script for Linux, macOS, and Windows bash environments.
# Usage: ./build.sh [debug]
# =============================================================================

# Exit immediately if any command fails
set -e

SCRIPT_DIR="$(dirname "$0")"
ROOT_DIR="$SCRIPT_DIR/.."

# Create build output directory if missing
mkdir -p "$ROOT_DIR/build"

DEBUG_ARG=""
if [ "$1" = "debug" ]; then
    DEBUG_ARG="-dDEBUG"
    echo "[SerpentASM] Building in DEBUG mode..."
else
    echo "[SerpentASM] Building in RELEASE mode..."
fi

# Detect suitable GCC cross-compiler or local compiler
if command -v x86_64-w64-mingw32-gcc &> /dev/null; then
    CC="x86_64-w64-mingw32-gcc"
    echo "[SerpentASM] Detected Linux/macOS cross-compilation environment."
elif command -v gcc &> /dev/null; then
    CC="gcc"
    echo "[SerpentASM] Detected standard GCC environment."
else
    echo "[SerpentASM] Error: Neither x86_64-w64-mingw32-gcc nor native gcc found."
    exit 1
fi

echo "[SerpentASM] Assembling src/main.asm..."
nasm -f win64 $DEBUG_ARG "$ROOT_DIR/src/main.asm" -o "$ROOT_DIR/build/main.obj"

echo "[SerpentASM] Linking build/main.obj using $CC..."
$CC "$ROOT_DIR/build/main.obj" -o "$ROOT_DIR/SerpentASM.exe" -lkernel32 -luser32 -lgdi32

echo "[SerpentASM] Build successful: SerpentASM.exe"
if [ "$CC" = "x86_64-w64-mingw32-gcc" ]; then
    echo "[SerpentASM] Non-Windows OS detected. You can run the game using:"
    echo "            wine ./SerpentASM.exe"
fi
exit 0
