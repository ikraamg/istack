# istack

A way to run many Claude Code sessions side by side, run some of them on a timer, and answer all of them from
your phone. It is a setup prompt, a few shell scripts and the lessons that made them reliable. It holds no
project code and no details of any one machine.

Start with [`PROMPT.md`](PROMPT.md): paste it into Claude Code on a new machine and it does the setup with you.

## The pieces

| Piece | What it does |
|---|---|
| [Tailscale](https://tailscale.com) | A private network between your machines and your phone. Everything below is reached over it, never the open internet. |
| [Herdr](https://herdr.dev) | Runs agent sessions in workspaces and panes, with a CLI to start, read and prompt them. |
| [Collie](https://github.com/AltanS/collie) | A phone app (PWA) for Herdr: a chat view of every session, push alerts, one-tap answers. Several machines join one Collie as a crew. |
| `bin/herdr-run-skill` | Runs one Claude prompt unattended in its own Herdr workspace, saves the final message as a report and logs how it ended. |
| `bin/herdr-followup` | Books a one-off run for a later date through the same runner ("check this on Friday"). |
| `bin/herdr-handoff` | Moves work out of a scheduled pane into a workspace of its own, so the job's next run cannot reset it. |
| `bin/herdr-runs` | One table: last run of every job, its tokens over 14 days, what the audit found late, follow-ups still to fire. |
| `bin/herdr-run-skill-audit` | Hourly. Flags a job that has not finished in its expected gap. A run that never started leaves no trace, so this is the only thing that notices. It also pings a heartbeat URL, so an outside monitor notices when the machine itself is off or offline. |
| `bin/claude-trust` | Trusts folders in Claude and skips the first-run screens, so unattended runs never stop on a dialog. |
| `bin/istack-pull` | Hourly `git pull` of this repo, so every machine runs the same scripts. |
| `claude/` | Hooks (one notices when you type into a scheduled pane; one stops an unattended run from merging, force-pushing, pushing to the default branch or posting to GitHub until you do), the `herdr`, `followup` and `herdr-workers` skills, and the `CLAUDE.md` lines that make sessions readable from a phone. |
| `collie/scheduled-runs/` | A Collie trick: the runs table and a "runs ok" chip on your phone. |
| `macos/`, `linux/` | Scheduling: launchd on macOS, systemd user timers on Linux. Both tested end to end. |

## How a day works

- **Scheduled runs.** launchd (or systemd) starts `herdr-run-skill <job> <checkout> <prompt> <minutes>`. It
  resets a clone only the scheduler uses, opens a workspace labelled `<job> MM-DD`, runs Claude with
  `SCHEDULED_AGENT_RUN=<job>` set, and waits. The outcome is one line in
  `~/.local/state/herdr-run-skill/history.log`, a report in `reports/<job>-<date>.md`, and an alert in Herdr
  and Notification Center. Collie shows the pane like any other session.
- **Stepping in.** You see a report on your phone and type a reply into that pane. The hook marks the pane
  in use, so the next run of any job leaves that checkout alone and works in a fresh worktree instead.
- **Handoffs.** Work bigger than a quick answer leaves the scheduled pane with `herdr-handoff "<prompt>"`. By
  default it starts a fresh session, after a no-context Claude reads the brief and names the facts it lacks.
  `--fork` copies the conversation instead. `herdr-handoff status` says what each one did, even after it closed.
- **Follow-ups.** `herdr-followup <job> "2026-12-20 09:00" "<prompt>" <checkout>` books a one-off run. Write
  the prompt for a stranger: the question, today's numbers, where the data is, what to report.
- **Several machines.** One always-on machine (the lead) runs the jobs; the laptop you type from joins its
  Collie crew. `herdr --machine <name>` drives another machine's panes; `ISTACK_PEER=<ssh host>` makes
  `herdr-runs` show that machine's runs too.

## Knobs

All optional environment variables, set in the job's plist or unit:

- `HERDR_RUN_SKILL_ENV`: names of variables to pass into the pane (the Herdr server starts it, not your shell).
- `HERDR_RUN_SKILL_LINK`: gitignored paths (keys, `.env`) a parallel worktree links from the main checkout.
- `HERDR_RUN_SKILL_PERMISSION_MODE`: replaces `--dangerously-skip-permissions`, for example `dontAsk`.
- `HERDR_RUN_SKILL_CLAUDE_ARGS`: extra `claude` arguments, such as a `--settings` file.
- `ISTACK_CHECKOUT`: the default checkout for `herdr-followup`.

## Lessons the scripts already handle

Each cost us hours or days before it became a line of code. The comments in `bin/` say where.

- A run that never starts writes nothing. Only an audit that compares "last finished" with the schedule catches it.
- macOS asks for file access again for the first non-Apple binary in a launchd job whenever its path changes,
  and the job sits on the dialog for hours. `scheduled-shell` is one fixed binary in front of every job, so one
  Full Disk Access grant covers them all. Rebuilding it changes its hash: grant it again.
- Two jobs in one checkout fight over git's lock. The runner keeps a lock per checkout and sends the second job
  to its own worktree.
- A scheduled run resets its checkout hard. Never point a job at a clone you work in.
- A new machine or checkout stops on Claude's first-run screens (security notes, folder trust, the
  bypass-permissions warning). The runner logs `blocked at start` and saves the screen to
  `<job>.blocked-screen.txt`, or logs `no-transcript` when the pane looked idle but Claude never ran.
  `claude-trust <clone>` prevents all three. A plain folder inherits a trusted parent's trust, but a git
  repo needs its own entry; its worktrees share it.
- Without `herdr integration install claude`, Herdr never learns the pane's session, so there is no
  transcript and no report (`no-transcript`).
- A turn can end while a background task it started is still running. The runner reads the transcript and
  waits for the result, or logs `unfinished`.
- When the Claude usage limit hits, every later run would wait out its timeout. The runner reads the reset time
  and skips runs until then.
- Keys typed before Claude's input box is ready are lost. The runner checks and types the prompt again.
- Herdr agent names are `[a-z][a-z0-9_-]{0,31}`; a longer name fails only when the job fires.
- A stale `index.lock` from a crashed git blocks every run. The runner removes one over an hour old.

## Heartbeat

The audit cannot report that its own machine is down. Put a ping URL in
`~/.config/herdr-run-skill/heartbeat-url` (one line, outside any repo) and the audit calls it every hour.
Any monitor that alerts when pings stop works:

- [healthchecks.io](https://healthchecks.io): free for 20 checks. Make a check with a 1 hour period and 30
  minutes grace, and paste its `https://hc-ping.com/<uuid>` URL.
- Sentry Crons: every Sentry plan includes one cron monitor. The URL is
  `https://<org ingest host>/api/<project id>/cron/<monitor slug>/<public key>/?status=ok`; the first
  `POST` with `{"status":"ok","monitor_config":{"schedule":{"type":"crontab","value":"45 * * * *"},"checkin_margin":20}}`
  creates the monitor. A missed check-in opens a high-priority issue, which Sentry emails by default.

Prove it once: change the schedule to every minute, wait three minutes for the alert, then change it back.

## On your phone

`collie/scheduled-runs/` is a Collie trick. Collie writes its own helper, so make the folder with Collie
and copy ours over it:

    collie trick init scheduled-runs && cp collie/scheduled-runs/* scheduled-runs/ && rm scheduled-runs/config.toml
    collie trick propose scheduled-runs        # a card on your phone; it runs only after your yes

Tricks are off on a new machine: `collie tricks on` first.

## Things to know that no script fixes

- **macOS needs a reboot before 49 days of uptime.** Past that, closed TCP connections never expire, local
  ports run out, and the machine drops off the network. Schedule the reboot.
- **Unattended runs skip permission prompts by default.** `claude/hooks/unattended-guard.py` refuses
  merges, force-pushes, pushes to main or master and GitHub writes until you step in. It matches command
  text, so it is a guard rail, not a sandbox: use `HERDR_RUN_SKILL_PERMISSION_MODE` and Claude Code's deny
  lists for anything stronger.
- **Logins in panes.** If scheduled panes say Claude is not logged in (a locked keychain over SSH or launchd),
  run `claude setup-token` and export the token from `~/.zshenv`, outside any repo. It expires after about a year.
- **Collie is shell access to your machine from your phone.** Keep it on `tailscale serve`, never `funnel`,
  and pair only your own devices.
- **Each fresh session starts with your whole `CLAUDE.md`, skills and tool list**, often 100k tokens.
  A handoff or a worker is not free; one per independent piece of work.

## Layout

    PROMPT.md                  the setup prompt
    install.sh                 macOS: link bin/, build scheduled-shell, load pull and audit
    bin/                       the runner scripts
    claude/                    hook, settings snippet, CLAUDE.md snippet
    macos/                     scheduled-shell.c, job and keep-awake plists
    linux/                     systemd units and porting notes
