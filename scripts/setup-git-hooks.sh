#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/.."

git config core.hooksPath .githooks
chmod +x .githooks/pre-push
chmod +x scripts/deploy-firebase.sh

echo "Git hook aktif: push öncesi Firebase dosyaları otomatik deploy edilir."
echo "Devre dışı bırakmak için: git config --unset core.hooksPath"
