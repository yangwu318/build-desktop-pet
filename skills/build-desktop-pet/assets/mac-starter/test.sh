#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
build="${PET_BUILD_DIR:-$PWD/build}"
mkdir -p "$build"
xcrun --sdk macosx swiftc -module-cache-path "$build/ModuleCache" Sources/Model.swift Tests/main.swift -o "$build/model-tests"
"$build/model-tests" "$PWD/Resources/pet.json"
if [[ "${1:-}" == "--window" ]]; then
    xcrun --sdk macosx swiftc -module-cache-path "$build/ModuleCache" Sources/{Model,Artwork,PetView}.swift \
        Tests/Window/main.swift -o "$build/window-tests"
    "$build/window-tests" "$PWD/Resources" "${2:-}"
fi
