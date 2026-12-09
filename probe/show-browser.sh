#!/usr/bin/env bash
# js.show in a real browser: Json.bend compiled, then probe/show.mjs's check
# run in headless WebKit and Chromium (Playwright's, from nixpkgs), as
# bend-frp's probe/browser.sh runs its page. From the repo root, the pinned
# bend on PATH (nix develop of bend-frp); prints a line per browser.
set -euo pipefail
root=$(pwd)
w=$(mktemp -d)
trap 'rm -rf "$w"' EXIT
pkgs() { nix build --inputs-from "$root" --no-link --print-out-paths "$@" | tail -1; }
core=$(pkgs nixpkgs#playwright-driver)
node=$(pkgs nixpkgs#nodejs)/bin/node
mesa=$(pkgs nixpkgs#mesa)
browsers=$(nix build --inputs-from "$root" --no-link --print-out-paths --impure --expr \
  '(builtins.getFlake "nixpkgs").legacyPackages.x86_64-linux.playwright-driver.browsers.override { withChromium = false; withChromiumHeadlessShell = true; withFirefox = false; }' | tail -1)
bend Json.bend -o "$w/json.mjs" > /dev/null
cp probe/show.mjs "$w/"
PLAYWRIGHT_BROWSERS_PATH=$browsers PLAYWRIGHT_SKIP_VALIDATE_HOST_REQUIREMENTS=true \
  __EGL_VENDOR_LIBRARY_FILENAMES=$mesa/share/glvnd/egl_vendor.d/50_mesa.json \
  LIBGL_DRIVERS_PATH=$mesa/lib/dri GBM_BACKENDS_PATH=$mesa/lib/gbm LIBGL_ALWAYS_SOFTWARE=1 \
  "$node" "$root/probe/show-browser.mjs" "$core" "$w" 2>&1 | grep -v 'Skipping host requirements\|Fontconfig'
