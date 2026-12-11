#!/bin/bash
# UserPromptSubmit: the first prompt in a scheduled or handoff pane is the job's own; on the second, you have stepped in.
[ -n "${SCHEDULED_AGENT_RUN:-}${HERDR_HANDOFF:-}" ] || exit 0
input=$(cat)
# A task notification arrives as a prompt but is not you typing.
jq -r '.prompt // ""' <<<"$input" | grep -q '<task-notification>' && exit 0
session=$(jq -r '.session_id // empty' <<<"$input")
[ -n "$session" ] || exit 0
count_file="${TMPDIR:-/tmp}/scheduled-pane-prompts-$session"
count=$(( $(cat "$count_file" 2>/dev/null || echo 0) + 1 ))
echo "$count" > "$count_file"
[ "$count" -eq 2 ] || exit 0
# While this workspace stays open, herdr-run-skill runs this checkout's jobs in worktrees of their own, so none resets it.
cwd=$(jq -r '.cwd // empty' <<<"$input")
markers="$HOME/.local/state/herdr-run-skill/in-use"
held_by=
checkout=$(git -C "${cwd:-$PWD}" rev-parse --show-toplevel 2>/dev/null) && [ -n "${HERDR_WORKSPACE_ID:-}" ] && {
  mkdir -p "$markers"
  checkout_real=$(cd "$checkout" && pwd -P)
  echo "$checkout_real" > "$markers/$HERDR_WORKSPACE_ID"
  # Any other marker on this checkout is older; avoid branch moves here while it is open.
  for marker in "$markers"/*; do
    other=$(basename "$marker")
    [ "$other" != "$HERDR_WORKSPACE_ID" ] && [ "$(cat "$marker")" = "$checkout_real" ] || continue
    timeout 3 herdr workspace get "$other" 2>&1 | grep -q workspace_not_found && continue
    held_by=$other; break
  done
}
[ -n "${SCHEDULED_AGENT_RUN:-}" ] || exit 0
if [ -n "$held_by" ]; then
  checkout_line="Workspace $held_by stepped into $checkout_real first and holds it, so do not move a branch here (switch, checkout, commit, reset, stash). Do any branch or commit work in a worktree of your own; reading, editing and specs here are fine."
else
  checkout_line="While this workspace is open, scheduled runs for this checkout work in worktrees of their own, so work here is safe from resets."
fi
jq -nc --arg checkout_line "$checkout_line" '{hookSpecificOutput: {hookEventName: "UserPromptSubmit", additionalContext: ("The user has stepped into a scheduled run. " + $checkout_line + " Answer a quick question here. For work beyond that, decide without asking and say your choice in one line: keep it here when it builds on this run, or run herdr-handoff once per independent piece of work (fresh by default, with a prompt that carries every fact; --fork only when re-explaining would lose detail) so this pane can be closed. A handoff whose pane is gone may have finished: run herdr-handoff status before starting one again.")}}'
