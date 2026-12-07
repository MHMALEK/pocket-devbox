.permissions.defaultMode = "auto"
| .permissions.disableBypassPermissionsMode = "disable"
| .model = $model
| .env.SECURITY_REVIEW_MODEL = $review_model
| .env.SG_AGENTIC_MODEL = $review_model
| .hooks.PreToolUse = [
    { "matcher": "Bash", "hooks": [ { "type": "command", "command": "/home/dev/.claude/hooks/guard-bash.sh" } ] },
    { "matcher": "Bash", "hooks": [ { "type": "command", "if": "Bash(git *)", "command": "/home/dev/.claude/hooks/leaks.sh" } ] }
  ]
| .hooks.PostToolUse = [ { "matcher": "Edit|Write", "hooks": [ { "type": "command", "command": "/home/dev/.claude/hooks/fmt.sh" } ] } ]
| .hooks.Stop = [ { "hooks": [ { "type": "command", "command": "/home/dev/.claude/hooks/check.sh" } ] } ]
| .hooks.Notification = [ { "matcher": "idle_prompt", "hooks": [ { "type": "command", "command": "/home/dev/.claude/hooks/notify-hook.sh idle" } ] } ]
| .hooks.StopFailure = [ { "hooks": [ { "type": "command", "command": "/home/dev/.claude/hooks/notify-hook.sh failure" } ] } ]
