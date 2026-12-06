#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")"

BUILD_DIR=build
TARGET=rawdogg
TYPE="${BUILD_TYPE:-Debug}"

configure() {
  cmake -S . -B "$BUILD_DIR" -G Ninja -DCMAKE_BUILD_TYPE="$TYPE" -DCMAKE_EXPORT_COMPILE_COMMANDS=ON;
}

build() {
    configure
    cmake --build "$BUILD_DIR" -j"$(nproc)"
    ln -sf "$BUILD_DIR/compile_commands.json" compile_commands.json
}

case "${1:-build}" in
    build)   build ;;
    run)     build; shift; cd "$BUILD_DIR" && exec "./$TARGET" "$@" ;;
    release) BUILD_TYPE=Release build ;;
    clean)   rm -rf "$BUILD_DIR" compile_commands.json ;;
    *)       echo "usage: $0 [build|run|release|clean]"; exit 1 ;;
esac
