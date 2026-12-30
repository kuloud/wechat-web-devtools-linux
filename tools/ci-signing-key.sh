#!/bin/bash
set -euo pipefail
if [[ -z "${GPG_SIGNING_KEY:-}" ]]; then
  echo "::notice::No GPG_SIGNING_KEY configured. Building without signing."
  echo "sign=false" >> "$GITHUB_OUTPUT"
  exit 0
fi
printf '%s' "$GPG_SIGNING_KEY" | base64 --decode | gpg --batch --import
fingerprint=$(gpg --batch --with-colons --list-secret-keys |
  awk -F: '$1 == "sec" { primary = 1 } primary && $1 == "fpr" { print $10; primary = 0 }')
if [[ ! "$fingerprint" =~ ^[A-F0-9]{40,64}$ ]]; then
  echo "::error::Expected one GPG signing key"
  exit 1
fi
echo "fingerprint=$fingerprint" >> "$GITHUB_OUTPUT"
echo "sign=true" >> "$GITHUB_OUTPUT"
