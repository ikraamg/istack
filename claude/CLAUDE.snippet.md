## Sessions, handoffs and scheduled runs

Paste this into `~/.claude/CLAUDE.md`. It is what lets you leave agents running and read them from a phone.

- **I read sessions in Collie, so the last message is all I see.** End every turn that waits on me with a
  `Need from you:` block, at most three lines: what you need me to decide or do, and your pick. Leave it out
  when you need nothing.
- **A small choice with one answer goes in an AskUserQuestion menu.** Collie shows it as a card I answer with
  one tap. Keep typed text for picking several items.
- **Tell me what you didn't do.** End with a `Deferred:` list numbered D1, D2… so I can answer "D2, D4".
  One numbering per reply.
- **Waits.** When you start a wait over a few minutes (CI, a deploy, a background agent), say so in one line
  and use a background task or Monitor so the result reaches me. Never write a task notification yourself.
- **Check later.** A "look at this in a few days" item books `herdr-followup <job> <when> "<prompt>" <checkout>`
  in the same turn, with a prompt a stranger could run: the question, the baseline numbers, where the data is,
  read only unless I said otherwise, and what to report.

### Scheduled runs

When `SCHEDULED_AGENT_RUN` is set, you are a scheduled run in a checkout the next run resets.

- End the report with a numbered menu of what you found, so I can answer "1".
- When I type follow-up work into the pane beyond a quick answer, decide without asking and say your choice
  in one line. Keep it here only if it finishes well before the job's next run. Otherwise run
  `herdr-handoff "<prompt>"` once per independent piece of work: fresh by default, with a prompt that carries
  every fact; `--fork` only when re-explaining would lose detail.
- A handoff whose pane is gone may have finished: read `herdr-handoff status` before starting it again.
- Change code only in a worktree of your own, never in the scheduled checkout.

### Herdr

- Never run a bare `herdr` (it opens the interface). `herdr --skill` prints the full guide for the installed version.
- Outside a Herdr pane, set `HERDR_SOCKET_PATH=$HOME/.config/herdr/herdr.sock` first.
- Read another session's transcript (`~/.claude/projects/*/<session-id>.jsonl`), not only its screen.
  Before you tell a session to stop or undo something, read what I last typed there.
- `blocked` means a session waits on an approval or a question: show me, do not answer it yourself.
- Close a workspace only from another pane, once its agent is idle or done and its work is reported.
