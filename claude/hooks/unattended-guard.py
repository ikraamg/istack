#!/usr/bin/env python3
# PreToolUse (Bash): a scheduled run or handoff nobody has typed into may not merge, force-push, push to the
# default branch, or post to GitHub. Once the user types in the pane, scheduled-pane-handoff.sh marks it and this allows all.
import json, os, re, sys

if not (os.environ.get("SCHEDULED_AGENT_RUN") or os.environ.get("HERDR_HANDOFF")):
    sys.exit(0)
workspace = os.environ.get("HERDR_WORKSPACE_ID", "")
if workspace and os.path.exists(os.path.expanduser(f"~/.local/state/herdr-run-skill/in-use/{workspace}")):
    sys.exit(0)

command = json.load(sys.stdin).get("tool_input", {}).get("command", "")
REFUSED = [
    (r"\bgh\s+pr\s+(merge|ready|review|comment|close|edit)\b", "change a pull request"),
    (r"\bgh\s+issue\s+(create|comment|close|edit|delete)\b", "change an issue"),
    (r"\bgh\s+(release|repo)\s+(create|delete|edit)\b", "change a release or repository"),
    (r"\bgh\s+api\b.*(-X|--method)\s*(POST|PATCH|PUT|DELETE)\b", "write through the GitHub API"),
    (r"\bgit\s+push\b.*(\s-f\b|--force)", "force-push"),
    (r"\bgit\s+push\b.*\s(\S+:)?(main|master)\b", "push to the default branch"),
]
for pattern, action in REFUSED:
    if re.search(pattern, command):
        print(f"unattended-guard: a scheduled run nobody has stepped into may not {action}. "
              "Put it in the report's menu for the user to pick.", file=sys.stderr)
        sys.exit(2)
