# istack on Linux

Tested on Ubuntu (arm64, systemd 25x) on 2026-12-11: a timer fired the runner with the right arguments, a
scheduled run finished `done` with its report, a handoff out of it ran logged in, and `herdr-runs` printed the
table. `herdr-followup` and `herdr-run-skill-audit` are macOS only (launchd); the replacements are below.

## Install

    curl -fsSL https://tailscale.com/install.sh | sh && sudo tailscale up --ssh
    curl -fsSL https://herdr.dev/install.sh | sh
    curl -fsSL https://claude.ai/install.sh | bash
    curl -fsSL https://colliepwa.dev/install.sh | sh          # then Collie's docs/install.md, Linux section
    sudo apt install jq git

    git clone <this repo> ~/istack && cd ~/istack
    for s in bin/*; do ln -sfn "$PWD/$s" ~/.local/bin/; done
    # Wrapper scripts, not symlinks: Ubuntu's Rust coreutils refuses to run under another name.
    for n in timeout date; do printf '#!/bin/sh\nexec %s "$@"\n' $n > ~/.local/bin/g$n; chmod +x ~/.local/bin/g$n; done

    herdr integration install claude                           # tells Herdr each pane's Claude session id
    mkdir -p ~/.config/systemd/user ~/.config/istack/jobs
    cp linux/systemd/* ~/.config/systemd/user/
    claude setup-token                                         # prints a token valid for about a year
    (umask 077; echo "CLAUDE_CODE_OAUTH_TOKEN=<that token>" > ~/.config/istack/claude.env)
    sudo loginctl enable-linger "$USER"                        # user services run with nobody logged in
    systemctl --user daemon-reload
    systemctl --user enable --now herdr.service istack-job-daily-check.timer
    systemctl --user list-timers

Then `claude-trust ~/src/<repo>-scheduled` for each scheduled clone (a git repo needs its own trust; its
worktrees share it). It also skips Claude's first-run screens (theme, security notes, trust, the bypass-permissions warning), which
a scheduled run cannot answer.

## What each piece needs

- `herdr.service` runs Herdr with no terminal. Panes inherit its environment, so it sets `PATH` (systemd's
  default leaves out `~/.local/bin`, and panes then say `claude: command not found`) and loads
  `~/.config/istack/claude.env`, so scheduled panes and handoffs are logged in.
- `istack-job@.service` reads `~/.config/istack/jobs/<job>.env` (`CHECKOUT`, `PROMPT`, `MINUTES`). The
  `"${PROMPT}"` quotes matter: a bare `$PROMPT` splits on spaces into several arguments.
- One `.timer` per job, copied from `istack-job-daily-check.timer`. `Persistent=true` runs a job missed while
  the machine was off.

## In place of the macOS-only parts

| macOS | Linux |
|---|---|
| `herdr-followup <job> <when> "<prompt>" <checkout>` | `systemd-run --user --on-calendar='2026-12-20 09:00' --unit=istack-fu-<job> ~/.local/bin/herdr-run-skill <job> <checkout> "<prompt>" 60` |
| `herdr-followup list` / `cancel` | `systemctl --user list-timers 'istack-fu-*'` / `systemctl --user stop istack-fu-<job>.timer` |
| `herdr-run-skill-audit` | not ported: `herdr-runs` shows `AUDIT NOT RUNNING`. A port reads `systemctl --user list-timers --all --output=json` instead of plists. |
| `scheduled-shell` + Full Disk Access | not needed |
| keep-awake plist | `sudo systemctl mask sleep.target suspend.target hibernate.target hybrid-sleep.target` |
| `osascript` notifications | skipped without error; Herdr and Collie still alert |
