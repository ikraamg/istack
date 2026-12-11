# istack on Linux

The scripts in `bin/` were written and are run on macOS. They are not tested on Linux. This is the list of what
to change, so a Linux box can run the same jobs. Nothing here needs root except keeping the box awake.

## What replaces what

| macOS | Linux |
|---|---|
| launchd plist per job | `systemd/istack-job@.service` plus one `.timer` per job, in `~/.config/systemd/user/` |
| `herdr-followup` (a plist that deletes itself) | `systemd-run --user --on-calendar='2026-12-20 09:00' --unit=istack-fu-<name> ~/.local/bin/herdr-run-skill <name> <checkout> "<prompt>" 60` |
| `scheduled-shell` + Full Disk Access | not needed: Linux has no per-binary file permission prompts |
| `caffeinate` keep-awake plist | `sudo systemctl mask sleep.target suspend.target hibernate.target hybrid-sleep.target` |
| jobs run only while you are logged in | `loginctl enable-linger $USER`, so user timers run with nobody logged in |
| `osascript` notifications | `notify-send` on a desktop; on a server rely on Herdr and Collie alerts |
| `pbcopy` | `wl-copy` (Wayland) or `xclip -selection clipboard` |

## Shell differences to fix in bin/

Link the GNU names first: `ln -s "$(command -v timeout)" ~/.local/bin/gtimeout` and the same for `gdate` to
`date`. Then these BSD forms remain:

- `date -j -f '%Y-%m-%d %H:%M' "$when" +%s` becomes `date -d "$when" +%s` (herdr-followup, herdr-run-skill-audit)
- `date -u -v-14d` becomes `date -u -d '-14 days'`; `date -v+1H` becomes `date -d '+1 hour'`
- `date -r <epoch>` becomes `date -d @<epoch>`; `date -r <file>` works as is
- `stat -f %m` becomes `stat -c %Y`
- `plutil` (the audit reads plists) becomes `systemctl --user list-timers --all --output=json`

## Install

    curl -fsSL https://tailscale.com/install.sh | sh && sudo tailscale up --ssh
    curl -fsSL https://herdr.dev/install.sh | sh
    curl -fsSL https://colliepwa.dev/install.sh | sh        # then follow Collie's docs/install.md, Linux section
    sudo apt install jq                                      # or your package manager
    for s in bin/*; do ln -sfn "$PWD/$s" ~/.local/bin/; done
    mkdir -p ~/.config/systemd/user ~/.config/istack/jobs
    cp linux/systemd/* ~/.config/systemd/user/
    systemctl --user daemon-reload && systemctl --user enable --now istack-job-daily-check.timer
    systemctl --user list-timers

Add hourly timers for `istack-pull` and `herdr-run-skill-audit` the same way (`OnCalendar=*-*-* *:40:00` and `*:45:00`).
