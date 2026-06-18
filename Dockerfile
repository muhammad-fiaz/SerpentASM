# =============================================================================
# File: Dockerfile
# Project: SerpentASM
# Description: Multi-stage Dockerfile to compile and execute SerpentASM.
# =============================================================================

# --- Stage 1: Build Environment ---
FROM ubuntu:22.04 AS builder

# Prevent interactive prompts during package installation
ENV DEBIAN_FRONTEND=noninteractive

# Install dependencies required for cross-compiling Win64 binaries on Linux
RUN apt-get update && apt-get install -y --no-install-recommends \
    build-essential \
    nasm \
    mingw-w64 \
    ca-certificates \
    && rm -rf /var/lib/apt/lists/*

# Set working directory
WORKDIR /app

# Copy the entire workspace into the builder
COPY . .

# Run the build script to compile the game using mingw-w64 cross-compiler
RUN chmod +x scripts/build.sh && ./scripts/build.sh

# --- Stage 2: Runtime Environment (Wine) ---
FROM ubuntu:22.04

# Prevent interactive prompts
ENV DEBIAN_FRONTEND=noninteractive

# Install Wine to run the compiled Windows binary, plus dependencies for GUI display forwarding
RUN dpkg --add-architecture i386 && \
    apt-get update && apt-get install -y --no-install-recommends \
    wine64 \
    wine32 \
    x11-apps \
    && rm -rf /var/lib/apt/lists/*

WORKDIR /app

# Copy the compiled executable and source files (like highscore/data if needed) from the builder stage
COPY --from=builder /app/SerpentASM.exe /app/
COPY --from=builder /app/scripts/ /app/scripts/

# Default Command: execute the game via Wine
CMD ["wine64", "/app/SerpentASM.exe"]
