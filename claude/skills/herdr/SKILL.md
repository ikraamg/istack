---
name: herdr
description: Read and talk to other Claude sessions running in Herdr - see what a session said or did, send it a prompt, wait for it to finish, hand follow-up work out of a scheduled pane, close a finished workspace. Use when asked to check on, read, message, prompt or close another session, pane or workspace, "what did the other session do", "tell the other session to…", or when herdr-handoff fails.
---

# Herdr: reading and talking across sessions

Herdr runs sessions in workspaces (one per job or task) and panes (one terminal each, usually one Claude
session). The upstream guide matches the installed version: `herdr --skill`. Never run a bare `herdr`: it
opens the interface.

## Before anything

- Inside a Herdr pane `HERDR_ENV=1` is set and the CLI just works. Outside one (cron, launchd, systemd,
  another terminal) set `export HERDR_SOCKET_PATH=$HOME/.config/herdr/herdr.sock` first.
- Every command answers JSON; errors are JSON on **stderr** with exit 1. Parse ids from answers, never guess.
- Another machine: `herdr --machine <name>` in front of every command. Its ids are its own.

## Find the session

```bash
herdr workspace list | jq -r '.result.workspaces[] | "\(.workspace_id) \(.agent_status) \(.label)"'
herdr agent list | jq -r '.result.agents[] | "\(.name // "-") \(.agent_status) \(.pane_id) \(.agent_session.value)"'
```

Scheduled runs are named after their job, and their workspace is labelled `<job> MM-DD`. Hand-started
agents usually have no name: target them by pane id (`w1:p1`).

## Read what it said

Best: the transcript. `agent_session.value` is the Claude session id (it needs
`herdr integration install claude`), and the file holds every turn, not only what is on screen:

```bash
f=$(ls ~/.claude/projects/*/<session-id>.jsonl)
jq -r 'select(.type=="user" and (.message.content|type)=="string") | .message.content' "$f" | tail -5   # what was asked
jq -r 'select(.type=="assistant") | .message.content[]? | select(.type=="text") | .text' "$f" | tail -40  # what it answered
```

Quick look at the screen (also the only way for a pane with no Claude):

```bash
herdr agent read <name-or-pane> --source recent-unwrapped --lines 200
```

## Talk to it

```bash
herdr agent get <name-or-pane> | jq -r .result.agent.agent_status   # idle/done = ready; working; blocked = a question is open
herdr agent prompt <name-or-pane> "..."                                 # send and return
herdr agent prompt <name-or-pane> "..." --wait --timeout 600000         # send and wait for it to settle
```

- Read the pane first. The user may be typing in it, and `blocked` means it waits on an approval or a
  question: show the user rather than answer it yourself.
- Before you tell a session to stop, undo or not do something, read its last user turns. The user types
  into panes directly, and a relay that trusts its own idea of what they want can overrule what they typed.
- A timeout does not mean the prompt was lost. Read before you send it again.
- Write the prompt so it stands alone: the session may have compacted since you last saw it.

## Hand work out of a scheduled pane

`herdr-handoff "<prompt>"` starts a clean session in a new workspace, so the job's next run cannot reset it;
the prompt must carry every fact the work needs. A session with no context reads the brief first and exit 4
lists the facts it lacks: add them, or pass `--brief-checked` when the new session can find them itself.
`--fork` copies the scheduled conversation instead, only when re-explaining would lose detail. Flags go
before the prompt. `herdr-handoff status` shows what each handoff from this run did, even after its pane
closed; once one has closed, a new handoff needs `--seen`, so a finished handoff is not run twice. A fresh
session still starts with the whole `CLAUDE.md`, skills and tools, so one per independent piece of work.

## Close a workspace

`herdr workspace close <workspace-id>` ends every process in it, with no confirmation. A session cannot
safely close its own workspace: close it from another pane, once that agent is `idle` or `done` and its work
is reported. Close only workspaces you made, or ones the user named.
