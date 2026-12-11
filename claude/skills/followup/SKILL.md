---
name: followup
description: Schedule a one-off Claude Code run for a later date (a check in a few days, a look after a deploy, a follow-up on a Deferred item), through the same herdr-run-skill runner, history and reports as the scheduled jobs. Use when the user says "check this in a few days", "follow up on", "schedule a check", "remind me to look at", or hands over a Deferred item with a date.
---

# Follow-up

A follow-up is a fresh Claude session that starts at a date you pick, in a clone only the scheduler uses,
with one prompt. Its outcome lands in `~/.local/state/herdr-run-skill/history.log` and
`reports/<job>-<date>.md` like any scheduled job, and `herdr-runs` shows it.

## Schedule one

macOS:

    herdr-followup <job-name> <when> "<prompt>" [checkout] [timeout-minutes]

- `job-name`: a lowercase letter, then lowercase letters, digits, `-` and `_`, 32 characters at most.
- `when`: `2026-11-06` (09:00) or `"2026-11-06 14:30"`, local time, in the future.
- `checkout`: a clone only the scheduler uses (it is reset hard); defaults to `$ISTACK_CHECKOUT`.
- `timeout-minutes`: defaults to 60.

`herdr-followup list` confirms it; `herdr-followup cancel <job-name>` drops it.

Linux:

    systemd-run --user --on-calendar='2026-11-06 09:00' --unit=istack-fu-<job> ~/.local/bin/herdr-run-skill <job> <checkout> "<prompt>" 60

`systemctl --user list-timers 'istack-fu-*'` confirms it; `systemctl --user stop istack-fu-<job>.timer` drops it.

## Write the prompt for a stranger

The session that runs it has none of this conversation. Put in the prompt:

1. What to check, as questions with the baseline to compare against (numbers and dates from today).
2. Where the data is: tables, logs, files, dashboards, the skill that already knows the queries.
3. The rules: read only unless the user said otherwise; no personal data in the report.
4. What to produce: a short report (the final message is saved as the report).

Quote the prompt once, in double quotes, with no unescaped double quotes inside it. Long prompts are fine.

## Proof it ran

`herdr-runs` prints the last run of every job, what the audit found late, and the follow-ups still waiting.
On macOS, a follow-up whose plist is still there two hours after its time never started (the machine was
off); the hourly audit reports it. Book it again with a new `when`.
