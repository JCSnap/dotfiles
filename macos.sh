#!/usr/bin/env bash
# Apply macOS system settings. Values match the laptop on 2026-11-30.
# Safe to re-run. Some settings need a logout to take effect.
#
# To capture a new setting: change it in System Settings, then run
#   defaults read <domain> <key>
# and add one line here.

set -euo pipefail

# Dock
defaults write com.apple.dock autohide -bool true
defaults write com.apple.dock show-recents -bool false
defaults write com.apple.dock orientation -string bottom

# Keyboard: fast key repeat
defaults write NSGlobalDomain KeyRepeat -int 2
defaults write NSGlobalDomain InitialKeyRepeat -int 30

# Appearance and scrolling
defaults write NSGlobalDomain AppleInterfaceStyle -string Dark
defaults write NSGlobalDomain com.apple.swipescrolldirection -bool false

# Finder
defaults write com.apple.finder ShowPathbar -bool true
defaults write com.apple.finder ShowStatusBar -bool true
defaults write com.apple.finder FXPreferredViewStyle -string Nlsv

# Trackpad: tap to click, three-finger drag
defaults write com.apple.AppleMultitouchTrackpad Clicking -bool true
defaults write com.apple.AppleMultitouchTrackpad TrackpadThreeFingerDrag -bool true
defaults write com.apple.driver.AppleBluetoothMultitouch.trackpad Clicking -bool true
defaults write com.apple.driver.AppleBluetoothMultitouch.trackpad TrackpadThreeFingerDrag -bool true

# Screenshots
mkdir -p "$HOME/Documents/Screenshots"
defaults write com.apple.screencapture location -string "$HOME/Documents/Screenshots"
defaults write com.apple.screencapture type -string png

killall Dock Finder SystemUIServer 2>/dev/null || true
echo "macOS settings applied. Log out and in for keyboard and trackpad changes."
