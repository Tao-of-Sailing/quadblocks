#!/bin/zsh
set -euo pipefail
cd "${0:A:h}"
mkdir -p .build
swiftc -warnings-as-errors Game/*.swift Tests/{BlockTests,TurnTests,WindowTests}.swift -o .build/UnitTests
.build/UnitTests "$@"
