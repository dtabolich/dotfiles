#!/usr/bin/env bash
set -euo pipefail
DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
ln -sfn "$DIR" ~/.dotfiles

# Refresh Homebrew metadata before activation. configuration.nix keeps
# onActivation.autoUpdate off, so `brew bundle` would otherwise read the cached
# formula API and `onActivation.upgrade = true` would find nothing to upgrade.
# A failed refresh must not block the switch.
if [ -x /opt/homebrew/bin/brew ]; then
  /opt/homebrew/bin/brew update --quiet || true
fi

# sudo resets PATH; resolve tools before elevating (same pattern as bootstrap.sh).
NIX_BIN="$(command -v nix)"
if command -v darwin-rebuild >/dev/null 2>&1; then
  DARWIN_REBUILD="$(command -v darwin-rebuild)"
  exec sudo "$DARWIN_REBUILD" switch --flake ~/.dotfiles#mac
fi

exec sudo "$NIX_BIN" run github:nix-darwin/nix-darwin/nix-darwin-26.05#darwin-rebuild -- \
  switch --flake ~/.dotfiles#mac
