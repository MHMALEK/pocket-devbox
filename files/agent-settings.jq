.permissions.defaultMode = "auto"
| .permissions.disableBypassPermissionsMode = "disable"
| .hooks.PreToolUse = [ { "matcher": "Bash", "hooks": [ { "type": "command", "command": "/home/dev/.claude/hooks/guard-bash.sh" } ] } ]
