#!/bin/bash
set -euo pipefail
onyx_repo="$(cd "$(dirname "$0")/.." && pwd)"
onyx_check_dir="$(mktemp -d "${TMPDIR:-/tmp}/onyx-checks.XXXXXX")"
trap 'rm -rf "$onyx_check_dir"' EXIT
cd "$onyx_repo"
swiftc -parse-as-library -module-cache-path "$onyx_check_dir/cache" \
  'Onyx Finance/TxType.swift' 'Onyx Finance/AppStorageType.swift' \
  'Onyx Finance/AppViewModel.swift' 'Onyx Finance/Fmt.swift' \
  'Onyx Finance/CashRunway.swift' 'Onyx Finance/FinanceExport.swift' 'Onyx Finance/ClientIdentifier.swift' \
  Tests/RunwayRegression.swift Tests/FinanceRegression.swift -o "$onyx_check_dir/checks"
"$onyx_check_dir/checks"
