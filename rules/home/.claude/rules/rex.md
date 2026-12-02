## Rex
In Rex a session is a project, a tab (`window` in the CLI) is one task, and a tab can hold
several panes (`block`s). The user follows agents in Rex's Activity sidebar (`cmd+.`).
- Never create a session for a task or for another agent.
- When Rex's start-up note asks you to name the session, the session gets the name of what all
  its tabs share, the project, such as `ourio` or `stash`, never your task. Keep a label that
  already names the project; rename only one that names a task or is a default. Your task's name
  goes on your tab: `rex window rename <task-label>`.
- Before creating a project's session, look for it in `rex ls`. Create it only when it is
  missing: `rex new <project> -c <checkout> --window <task>`.
- To hand a task to a new agent, open a tab in the project's session and let Claude Code make
  the worktree. `--worktree` creates `<checkout>/.claude/worktrees/<task-label>` on a branch
  `worktree-<task-label>` from `origin/HEAD`, and offers to remove it when the agent exits:
  ```sh
  rex window new -s <project> <task-label> -c <checkout> --focus=false \
    --json -- claude --worktree <task-label> "$(cat <prompt-file>)"
  ```
  Write the prompt file with a quoted heredoc (`<<'EOF'`). It states the goal, the scope, how
  to validate and where to stop. Only use `git worktree add` yourself when the task must start
  from a branch other than the default one.
- A worktree folder holds the checkout and nothing else: build output stays where the tool
  puts it, scratch files go in your scratchpad, and what the user should see goes in
  `artifact-dir`. If Claude asks whether to trust the folder of one of the
  user's own repositories, answer with `rex send-key -s <project> -b <block> down enter`.
- Helpers for your task (a dev server, logs, a second agent on the same worktree) go in a
  floating pane in your tab, minimized, not in a new tab:
  ```sh
  rex api call -s "$REX_SESSION" session.new_layer '{"bounds":[0.1,0.1,0.8,0.8],"layout":
    {"block":{"flavor":"com.superlogical.terminal.shell","label":"<label>",
    "options":{"command":["<program>","<arg>"],"cwd":"<dir>"}}}}'
  rex api call -s "$REX_SESSION" session.set_layer_state '{"layer_id":"<layer_id>","state":"minimized"}'
  ```
- To follow another agent: `rex block call -s <session> -b <block> program_status` gives its
  state (working, blocked, done), `rex capture -s <session> -b <block> --trim` its screen, and
  `rex send -s <session> -b <block> '<text>'` then `rex send-key ... enter` sends it a message.
- On a host, add `-S <host>` (for example `rex -S pc ls`). A host's checkouts are on the host.
