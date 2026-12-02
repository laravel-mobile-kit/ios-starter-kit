#!/bin/bash
set -euo pipefail

# ============================================================
# generate_api_client.sh — Writes the typed API client from the
#   API's OpenAPI document with swift-openapi-generator.
#
#   scripts/generate_api_client.sh                  # rewrite the client from OpenAPI/openapi.json
#   scripts/generate_api_client.sh --from <file>    # take a new document first, then rewrite
#   scripts/generate_api_client.sh --check          # fail if the client does not match the document
#
#   The document is the one the Laravel app exports:
#       php artisan scramble:export --path=openapi.json
#   The generator is the version pinned in Tools/; its configuration
#   sits next to the document.
# ============================================================

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
SPEC="$ROOT_DIR/OpenAPI/openapi.json"
CONFIG="$ROOT_DIR/OpenAPI/openapi-generator-config.yaml"

# The app folder is the one holding Data/ — it is renamed by `make new-app`.
CLIENT_DIR="$(/usr/bin/find "$ROOT_DIR" -maxdepth 4 -type d -path '*/Data/Network/Generated' -not -path '*/.build/*' | head -n 1)"
if [[ -z "$CLIENT_DIR" ]]; then
    echo "❌ No Data/Network/Generated folder found under $ROOT_DIR" >&2
    exit 1
fi

check=false
source_spec=""
while [[ $# -gt 0 ]]; do
    case "$1" in
        --check) check=true; shift ;;
        --from)
            source_spec="${2:-}"
            if [[ ! -f "$source_spec" ]]; then
                echo "❌ --from needs an OpenAPI document; no file at '$source_spec'" >&2
                exit 2
            fi
            shift 2 ;;
        *) echo "❌ Unknown option $1" >&2; exit 2 ;;
    esac
done

work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT

spec="${source_spec:-$SPEC}"
mkdir -p "$work/client"
# The generator reports its configuration on stderr; show it only on failure.
if ! swift run --quiet --package-path "$ROOT_DIR/Tools" swift-openapi-generator generate "$spec" \
    --config "$CONFIG" \
    --output-directory "$work/client" >"$work/generator.log" 2>&1; then
    cat "$work/generator.log" >&2
    exit 1
fi

if [[ "$check" == true ]]; then
    status=0
    if [[ -n "$source_spec" ]] && ! diff -u "$SPEC" "$source_spec"; then
        echo "❌ OpenAPI/openapi.json is behind the API; run scripts/generate_api_client.sh --from $source_spec" >&2
        status=1
    fi
    if ! diff -ru "$CLIENT_DIR" "$work/client"; then
        echo "❌ The generated client is out of date; run scripts/generate_api_client.sh" >&2
        status=1
    fi
    if [[ "$status" == 0 ]]; then
        echo "✅ The generated client matches the OpenAPI document."
    fi
    exit "$status"
fi

if [[ -n "$source_spec" ]]; then
    cp "$source_spec" "$SPEC"
fi
rm -rf "$CLIENT_DIR"
cp -R "$work/client" "$CLIENT_DIR"
echo "✅ Wrote $(ls "$CLIENT_DIR" | tr '\n' ' ')to ${CLIENT_DIR#"$ROOT_DIR"/}"
