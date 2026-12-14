#!/bin/bash
set -eu
cd "$(dirname "$0")"
mkdir -p build
clang++ -O3 -std=c++20 -Wno-c++11-narrowing -fobjc-arc -framework Metal -framework Foundation native/bake.mm -o build/bake
build/bake "${1:-96}"
