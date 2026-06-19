# =============================================================================
# File: Dockerfile
# Project: SerpentASM
# Description:
#     Multi-stage Dockerfile that cross-compiles SerpentASM on Linux using
#     NASM + MinGW-w64, then bundles the Windows .exe with Wine so it can
#     be launched anywhere a display server is available (X11 / XQuartz).
#
# Usage (Linux):
#     docker build -t serpentasm .
#     docker run -it --rm -e DISPLAY=$DISPLAY -v /tmp/.X11-unix:/tmp/.X11-unix serpentasm
#
# Usage (Windows via WSLg / VcXsrv):
#     docker build -t serpentasm .
#     docker run -it --rm -e DISPLAY=host.docker.internal:0 serpentasm
#
# NOTE: SerpentASM is a Windows-native (Win32/GDI) application.
#       Docker is provided as an optional convenience for Linux and macOS users.
#       Running natively on Windows (SerpentASM.exe) is the primary use case.
# =============================================================================

# -----------------------------------------------------------------------------
# Stage 1 — Builder: Cross-compile the Windows executable on Linux
# -----------------------------------------------------------------------------
FROM ubuntu:24.04 AS builder

LABEL maintainer="Muhammad Fiaz <https://github.com/muhammad-fiaz>"
LABEL description="SerpentASM cross-compilation builder stage"

ENV DEBIAN_FRONTEND=noninteractive

# Install NASM assembler and MinGW-w64 Windows cross-compiler toolchain
RUN apt-get update && apt-get install -y --no-install-recommends \
        nasm \
        mingw-w64 \
        binutils-mingw-w64-x86-64 \
        ca-certificates \
    && rm -rf /var/lib/apt/lists/*

WORKDIR /build

# Copy entire project workspace into the build stage
COPY . .

# Ensure the build script is executable and run it
RUN chmod +x scripts/build.sh && ./scripts/build.sh

# -----------------------------------------------------------------------------
# Stage 2 — Runtime: Wine environment to execute the compiled .exe
# -----------------------------------------------------------------------------
FROM ubuntu:24.04 AS runtime

LABEL maintainer="Muhammad Fiaz <https://github.com/muhammad-fiaz>"
LABEL description="SerpentASM runtime (Wine) — for Linux/macOS users"

ENV DEBIAN_FRONTEND=noninteractive

# Enable 32-bit architecture (required by Wine)
RUN dpkg --add-architecture i386

# Install Wine (64-bit runner) and minimal X11 client tools for display forwarding
RUN apt-get update && apt-get install -y --no-install-recommends \
        wine64 \
        wine32:i386 \
        libgl1 \
        libpulse0 \
        xdg-utils \
    && rm -rf /var/lib/apt/lists/*

# Create a non-root user for safer execution
RUN useradd -ms /bin/bash serpentuser
USER serpentuser
WORKDIR /home/serpentuser/SerpentASM

# Configure Wine to run silently (suppress first-run dialogs)
ENV WINEPREFIX=/home/serpentuser/.wine
ENV WINEDEBUG=-all
ENV DISPLAY=:0

# Copy compiled executable from builder
COPY --from=builder /build/SerpentASM.exe ./SerpentASM.exe

# Copy runtime assets required by the game
COPY --from=builder /build/config.toml    ./config.toml
COPY --from=builder /build/assets/        ./assets/
COPY --from=builder /build/sound/         ./sound/

# Initialize the Wine prefix silently before first run
RUN wineboot --init 2>/dev/null || true

# Default command: launch SerpentASM.exe through Wine
CMD ["wine64", "SerpentASM.exe"]
