#!/bin/bash
# macOS: links bin/ into ~/.local/bin, builds scheduled-shell, loads the hourly pull and the hourly audit.
# Run it again after the clone moves. Linux: see linux/README.md.
set -euo pipefail
[ "$(uname)" = Darwin ] || { echo "macOS only; see linux/README.md" >&2; exit 1; }
repo=$(cd "$(dirname "$0")" && pwd)
state="$HOME/.local/state/herdr-run-skill"
mkdir -p "$HOME/.local/bin" "$state" "$HOME/Library/LaunchAgents"
for script in "$repo"/bin/*; do ln -sfn "$script" "$HOME/.local/bin/"; done
for tool in herdr jq gtimeout gdate; do command -v "$tool" >/dev/null || echo "missing: $tool (brew install herdr jq coreutils)"; done

# A rebuild changes the binary's code hash, and macOS then asks for Full Disk Access again; build once.
shell="$HOME/.local/bin/scheduled-shell"
if [ ! -x "$shell" ]; then
  cc -O2 -o "$shell" "$repo/macos/scheduled-shell.c"
  codesign -fs - --identifier local.istack.scheduled-shell "$shell"
  echo "now give $shell Full Disk Access: System Settings > Privacy & Security > Full Disk Access, + , Cmd-Shift-G"
fi

load_hourly() { # label, minute, script
  local plist="$HOME/Library/LaunchAgents/$1.plist"
  cat >"$plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
	<key>Label</key><string>$1</string>
	<key>ProgramArguments</key><array><string>$shell</string><string>$repo/bin/$3</string></array>
	<key>StandardErrorPath</key><string>$state/$3.launchd.log</string>
	<key>StandardOutPath</key><string>$state/$3.launchd.log</string>
	<key>StartCalendarInterval</key><dict><key>Minute</key><integer>$2</integer></dict>
</dict>
</plist>
PLIST
  launchctl bootout "gui/$(id -u)/$1" 2>/dev/null || true
  launchctl bootstrap "gui/$(id -u)" "$plist"
}
load_hourly local.istack.pull 40 istack-pull
load_hourly local.istack.audit 45 herdr-run-skill-audit
echo "installed; add jobs from macos/job.plist.example, then run herdr-runs"
