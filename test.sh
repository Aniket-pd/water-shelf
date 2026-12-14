#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
mkdir -p .build
swiftc -target "$(uname -m)-apple-macosx14.0" Sources/History.swift Sources/Pour.swift Sources/Usage.swift Sources/Workload.swift Tests/main.swift -lsqlite3 -o .build/tests
.build/tests
