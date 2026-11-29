-- Agent tools that Rex doesn't have itself: agent history and token usage.
-- Tasks, attention and floating panes are Rex's own (see the rex rule).
-- init.lua loads every file in conf.d.

local shell = "com.superlogical.terminal.shell"
local bin = os.getenv("HOME") .. "/.local/bin/"

-- Opens COMMAND in a floating layer over the current window. The layer
-- closes when the command exits.
local function overlay(command, bounds)
  local _, err = rex.session.new_layer{
    bounds = bounds or { 0.1, 0.08, 0.8, 0.84 },
    focus = true,
    layout = rex.layout.block{ flavor = shell, options = { command = command } },
  }
  if err ~= nil then error(err, 0) end
end

rex.action{
  name = "agent_history",
  title = "Search Agent History…",
  description = "Search and resume Claude Code and Codex sessions",
  category = "Agents",
  run = function()
    overlay({ "sh", "-c",
      'if command -v agent-history-rex >/dev/null; then exec agent-history-rex; ' ..
      'else exec agent-history browse; fi' })
  end,
}

rex.action{
  name = "tokens_dashboard",
  title = "Agent Token Usage",
  description = "Token usage dashboard, opened on the focused agent",
  category = "Agents",
  args = { pane = "string?" },
  run = function(ctx, args)
    overlay({ "env", "AGENT_TOKENS_PANE=" .. (args.pane or ctx.block_id or ""),
      bin .. "agent-tokens" })
  end,
}

-- Shortcuts set in the app with Change Shortcut… take precedence over these.
rex.bind("shift+cmd+h", "agent_history")
rex.bind("shift+cmd+u", "tokens_dashboard")
