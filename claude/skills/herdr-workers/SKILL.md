---
name: herdr-workers
description: Split a big investigation or build into parallel Claude worker sessions in Herdr panes, while this session stays the lead that steers, reads their findings and decides. Use for sweeps and audits with independent parts (performance, security, a support backlog), when one context would fill up with raw query output, or when the user says "use other sessions", "fan out", "leverage herdr".
---

# Herdr workers: lead one session, work in several

The lead (this session) keeps a clear head: it writes briefs, reads findings, cross-checks them and
talks to the user. Workers do the digging in their own context and write findings to a notes file.
For Herdr terms and reading another session, see the `herdr` skill.

Use it when the parts are independent and each needs many tool calls. Do not use it for a handful of
calls: each worker starts near 105k tokens of instructions.

## Start

1. Write one brief per worker in the scratchpad. It must stand alone: the goal, what is already settled
   or shipped (so it is not re-found), the data sources, and the output shape (ranked findings with
   evidence, plus dead ends).
2. Start each one:

   ```bash
   ~/.claude/skills/herdr-workers/bin/worker-spawn <team> <worker-name> <brief-file>
   ```

   It opens a tab labelled `<team>` in this workspace (first worker), splits it for the next, starts
   `claude --dangerously-skip-permissions`, and sends the brief plus fixed worker rules: append
   findings to `$TMPDIR/claude-workers/<team>/<name>.md`, end with `STATUS: done`, read-only on
   prod, no edits in the lead's checkout (own worktree if it must try code), no PR, post, merge or deploy.
   Names: `[a-z][a-z0-9_-]{0,31}`, e.g. `perf-db`.

   `worker-spawn --fork ...` starts the worker as a copy of the lead's conversation (`claude --resume
   <lead> --fork-session`), so the brief can be a few lines. Use it for small jobs that need what the lead
   already knows: verifying a finding, building one fix. Open the brief with "You are a FORK of the lead,
   now a worker: do not spawn or prompt agents", or it may act as the lead. Use a fresh worker when the
   lead's context is large and the job needs little of it.
3. Watch them under Monitor (30 min max, re-arm on expiry):

   ```bash
   ~/.claude/skills/herdr-workers/bin/worker-watch <team>
   ```

   One event per new finding heading, `STATUS:` line, or a worker going idle, blocked or done.

## Steer

- Read a worker's notes file, not its screen. `herdr agent read <name> --source recent-unwrapped --lines 80`
  when you need to see what it is doing now.
- Redirect, ask for proof, or widen scope: `herdr agent prompt <name> "..."`. Write it to stand alone.
- `blocked` means a permission or question dialog: read it, and show the user if it is theirs to answer.
- Attack the findings before they reach the user: re-run the key query yourself, check one claim per
  worker against the code. A worker's confident number is a claim, not a proof.
- Two workers finding the same cause: keep one, tell the other to drop it.

## Finish

- Merge the notes into one ranked list for the user; credit nothing, cite the evidence.
- Fixes go through the normal rules (branch, PR, review). A worker may build one fix in its own worktree
  when the lead asks it to; the lead reviews the diff before anything is merged.
- Close the tab's workspace panes once every worker is idle and its notes are read:
  `herdr pane close <pane-id>` for each (never the lead's pane). Save durable findings to memory.
