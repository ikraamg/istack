# The setup prompt

Clone this repo, open Claude Code in it, and paste everything below the line.

---

Set up istack on this machine. Read `README.md`, `claude/CLAUDE.snippet.md` and, on Linux, `linux/README.md`
first. Do each step, prove it worked, then go to the next. Stop and ask me only for things that need my
hands (a password, a system dialog, my phone) and say exactly what to click.

1. **Which machine is this?** Ask me one question: is this the always-on machine that runs scheduled jobs
   (the lead), or a laptop I type from? A laptop skips steps 6 to 9.
2. **Tailscale.** Install it if `tailscale status` fails (macOS: the standalone app from tailscale.com; Linux:
   `linux/README.md`). Sign me in. In the admin console, MagicDNS and HTTPS certificates must be on: Collie
   needs both. Prove it: `tailscale status` lists this machine, and `tailscale ssh` or plain `ssh` reaches my
   other machine by its MagicDNS name. Add a short `Host` alias in `~/.ssh/config` for each other machine.
3. **Herdr.** Install it (`brew install herdr` or `curl -fsSL https://herdr.dev/install.sh | sh`). Read
   `herdr --skill`. Run `herdr integration install claude`: without it Herdr never learns a pane's Claude
   session, and every scheduled run ends `no-transcript` with no report. Prove it: `herdr workspace list`
   answers JSON while Herdr runs. Linux has no app to keep Herdr running: use `linux/systemd/herdr.service`.
4. **Collie.** Follow Collie's own guide (github.com/AltanS/collie, `docs/five-minute-install.md`): install,
   `collie start`, publish with `tailscale serve` (never `tailscale funnel`), `collie hooks install`,
   `collie push-keys`. Then `collie qr` and walk me through adding it to my phone's home screen and
   `collie pair`. Prove it: `collie doctor` is clean and I see this machine's sessions on my phone. On a second
   machine, join the lead's crew (`collie crew` / `collie join`) so all sessions show in one Collie.
5. **Claude Code wiring.** Copy `claude/hooks/*` to `~/.claude/hooks/` and `claude/skills/*` to
   `~/.claude/skills/`, merge
   `claude/settings.snippet.json` into `~/.claude/settings.json` (keep what is there), and append
   `claude/CLAUDE.snippet.md` to `~/.claude/CLAUDE.md`. Show me the diff of both files before you save.
6. **Runner (lead only).** macOS: `./install.sh`, then walk me through giving `~/.local/bin/scheduled-shell`
   Full Disk Access. Linux: follow `linux/README.md`. Prove it: `herdr-runs` prints a table and no
   `AUDIT NOT RUNNING` once the audit has run.
7. **Keep it awake (lead only).** macOS: load `macos/keep-awake.plist`. Linux: mask the sleep targets and
   `loginctl enable-linger`. Tell me the macOS 49-day uptime bug in README and when the next reboot is due.
8. **A scheduled checkout (lead only).** Ask me which repo the jobs work in, and clone it again to a path
   only the scheduler uses (for example `~/src/<repo>-scheduled`). Never point a job at a checkout I work in:
   every run resets it hard. Then `claude-trust <the folder that holds that clone>`: it trusts that folder and
   every folder under it (worktrees included) and skips Claude's first-run screens, which a scheduled run
   cannot answer (it would end `blocked at start` or `no-transcript`). Quit any open Claude session first:
   Claude rewrites `~/.claude.json` while it runs.
9. **Prove the loop (lead only).** Book a follow-up five minutes out:
   `herdr-followup istack-smoke "<now + 5 min>" "Say hello, then run herdr-handoff --brief-checked \"Write the date to /tmp/istack-handoff\"" <checkout> 10`.
   Watch it start in Herdr and in Collie, then check `herdr-runs`, the report in
   `~/.local/state/herdr-run-skill/reports/`, `herdr-handoff status` and `/tmp/istack-handoff`. Close the two
   workspaces once both are done. Then help me add my first real job from `macos/job.plist.example` (or the
   systemd timer).
10. **Report.** One short list: what is installed, what each check showed, what still needs my hands.

Rules: nothing from this machine (hostnames, tokens, emails, repo names) goes into the istack repo. Secrets
live in `~/.zshenv` or a keychain, never in a repo.
