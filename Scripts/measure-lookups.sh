#!/bin/bash
# Times real lookups with the app's own requests, and compares Claude with and without thinking, and OpenAI with medium effort.
# It sends billed requests, so run it by hand only.
# Usage: Scripts/measure-lookups.sh [rounds, 5 by default]
# Keys come from ANTHROPIC_API_KEY and OPENAI_API_KEY. Without either, the script asks for the Claude key without showing it.
# OpenAI also needs OPENAI_MODEL. CLAUDE_MODEL replaces the default Claude model.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
BINARY="${ROOT}/.build/measure-lookups"

cd "$ROOT"
mkdir -p .build
SOURCES=(Scripts/measure-lookups.swift
    Interdict/Lookup/{Language,LookupError,LookupTask,Sense,SourceLanguage,TextKind}.swift
    Interdict/Services/{APIKeyFormat,DiagnosticLog,KeychainConfiguration,KeychainError,KeychainStore}.swift
    Interdict/System/{Duration+Milliseconds,HTTPClient,LineSequence,SecItemAPI,URLSession+HTTPClient}.swift)
while IFS= read -r file; do
    SOURCES+=("$file")
done < <(find Interdict/Providers -name '*.swift')
xcrun swiftc -swift-version 6 -O -parse-as-library "${SOURCES[@]}" -o "$BINARY"

if [ -z "${ANTHROPIC_API_KEY:-}" ] && [ -z "${OPENAI_API_KEY:-}" ]; then
    read -rsp "Claude API key: " ANTHROPIC_API_KEY
    echo
    export ANTHROPIC_API_KEY
fi
"$BINARY" "$@"
