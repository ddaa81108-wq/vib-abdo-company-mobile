#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
exec dart tool/decode_google_services_json.dart
