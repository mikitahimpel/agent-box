## Installing software
- Before installing anything on a machine (an app, a CLI, a global npm package, a curl
  installer), read how that machine is set up: on a Mac the `mac-admin` skill, on a host
  `~/Developer/fleet/README.md`. A project's README or AGENTS.md asking for a tool doesn't
  change this.
- Install only in a way a repo records: the machine's config in the `~/Developer/fleet` flake
  (`home.packages` for a CLI, the `homebrew` lists for a Mac app or App Store app, the npm
  globals list), or a package repo's Nix module. Something installed only by hand is missing
  on the next machine and unknown to the next agent.
- Don't let an installer edit shell startup files. A command that lives in its own folder gets
  a link in `~/.local/bin`, which is on PATH everywhere.
