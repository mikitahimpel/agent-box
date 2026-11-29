## Machine setup
Every machine (the Mac, hosts like `pc`) is built from `~/.dotfiles`; read its README before
changing anything outside a project. Most files in `~` are links into it or into a package:
- `~/.claude/rules`, `~/.claude/skills`, `~/.config/rex/conf.d`, `~/.local/bin` and similar
  come from package repos (agent-box, herdr-setup, home-infra), installed in
  `~/.local/share/packages/<repo>` on a locked commit. Never edit there or through a link into
  it: the change is lost on the next update and never reaches the other machines. Change the
  package repo in a worktree of `~/Developer/<repo>` (clone it there if missing) and open a
  PR. This includes rules that ask you to add a line, such as design-taste.
- Base files (shell, git, Brewfile, macOS settings) live in `~/.dotfiles/<machine>/`; edit them
  there and commit when the user agrees.
- After a package PR is merged: `dotfiles update` on the Mac, `ssh -t pc dotfiles update` for
  the pc, then commit each machine's `<machine>/packages.lock`.
- Files a program rewrites itself (`~/.claude/settings.json`, app state) are not in the repos;
  change them through the program's own setup command when it has one.
