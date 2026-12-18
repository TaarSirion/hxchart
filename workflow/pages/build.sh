#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
cd "$ROOT_DIR"

mkdir -p docs/demos/html docs/demos/haxeui

haxe workflow/pages/html/demo.hxml
haxe workflow/pages/haxeui/demo.hxml
haxe workflow/pages/demos.hxml

cp workflow/pages/html/index.html docs/demos/html/index.html
cp workflow/pages/haxeui/index.html docs/demos/haxeui/index.html
python3 workflow/pages/inject-html-demo.py
