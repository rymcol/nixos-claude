#!/usr/bin/env bash
# Rewrite sources.json for the latest Claude Code release, or for the version
# given as the first argument.
#
# Hashes are taken from the manifest Anthropic publishes next to each release,
# so nothing is downloaded except two small text files.
set -euo pipefail

base="https://downloads.claude.ai/claude-code-releases"
platforms='["linux-x64", "linux-arm64", "darwin-arm64"]'

cd "$(dirname "$0")/.."

version="${1:-$(curl -fsSL "$base/latest")}"
if [[ ! $version =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]]; then
  echo "update: unexpected version string: $version" >&2
  exit 1
fi

manifest="$(curl -fsSL "$base/$version/manifest.json")"

# jq -e fails the script if the manifest is for another version or any
# checksum is missing or malformed, leaving sources.json untouched.
new="$(jq -e --arg version "$version" --argjson platforms "$platforms" '
  if .version != $version then
    error("manifest is for \(.version), expected \($version)")
  else . end
  | . as $m
  | {
      version: $m.version,
      platforms: (
        $platforms
        | map({
            key: .,
            value: (
              $m.platforms[.].checksum
              | if type == "string" and test("^[0-9a-f]{64}$") then .
                else error("bad or missing checksum in manifest")
                end
            )
          })
        | from_entries
      )
    }
' <<<"$manifest")"

printf '%s\n' "$new" >sources.json
echo "sources.json: $version"
