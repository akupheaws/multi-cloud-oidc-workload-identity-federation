#!/usr/bin/env bash
set -euo pipefail
tmp=$(mktemp -d)
trap 'rm -f "$tmp/actionlint" "$tmp/check.tar.gz"; rmdir "$tmp"' EXIT
cd "$tmp"
curl -fsSL https://github.com/rhysd/actionlint/releases/download/v1.7.12/actionlint_1.7.12_linux_amd64.tar.gz -o check.tar.gz
echo '8aca8db96f1b94770f1b0d72b6dddcb1ebb8123cb3712530b08cc387b349a3d8  check.tar.gz' | sha256sum -c -
tar xzf check.tar.gz actionlint
cd - >/dev/null
"$tmp/actionlint" .github/workflows/*.yml
