#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PRESETS_DIR="$SCRIPT_DIR/presets"
FONT_DIR="$SCRIPT_DIR/maple-font"

if [[ ! -d "$PRESETS_DIR" ]]; then
  echo "Presets directory not found: $PRESETS_DIR" >&2
  exit 1
fi

if [[ ! -d "$FONT_DIR" ]]; then
  echo "Cloning maple-font into $FONT_DIR..."
  git clone --depth 1 https://github.com/subframe7536/maple-font.git "$FONT_DIR"
fi

shopt -s nullglob
presets=("$PRESETS_DIR"/*.json)
shopt -u nullglob

if [[ ${#presets[@]} -eq 0 ]]; then
  echo "No JSON presets found in $PRESETS_DIR" >&2
  exit 1
fi

echo "Available presets:"
for i in "${!presets[@]}"; do
  echo "  [$((i+1))] $(basename "${presets[$i]}")"
done

read -r -p "Select a preset [1-${#presets[@]}]: " choice
if ! [[ "$choice" =~ ^[0-9]+$ ]] || (( choice < 1 || choice > ${#presets[@]} )); then
  echo "Invalid selection." >&2
  exit 1
fi

preset="${presets[$((choice-1))]}"
echo "Selected: $(basename "$preset")"

if ! command -v jq >/dev/null 2>&1; then
  echo "jq is required but not installed." >&2
  exit 1
fi

default_name="$(jq -r '.family_name // ""' "$preset")"

read -r -p "Font family name [${default_name}]: " font_name
font_name="${font_name:-$default_name}"

target_config="$FONT_DIR/config.json"
jq --arg name "$font_name" '.family_name = $name' "$preset" > "$target_config"

echo "Wrote config to $target_config with family_name=$font_name"
echo "Building font..."

cd "$FONT_DIR"

if [[ ! -d ".venv" ]]; then
  echo "Creating virtual environment with uv..."
  uv venv
fi

echo "Syncing dependencies..."
uv sync

uv run build.py "$@"
