#!/bin/bash
set -eu
cd "$(dirname "$0")"
mkdir -p build
legacy=/Library/Developer/CommandLineTools/SDKs/MacOSX15.4.sdk
if [[ -z "${SDKROOT:-}" && -d "$legacy" ]]; then export SDKROOT="$legacy"; fi
swiftc Sources/Rule.swift Tests/main.swift -o build/rules
build/rules
swiftc -target "$(uname -m)-apple-macosx14.0" Sources/{ClockModel,Camera,Rule,Activity}.swift Tests/Session.swift -o build/session
build/session
