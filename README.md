# agent-box

Set up machines for running coding agents remotely with the [Herdr](https://herdr.dev) app and herdr-core (`hc`), Tailscale and Proton Pass. Every machine is either a **host** (agents run there: Linux including a Raspberry Pi, or WSL on Windows) or a **client** (you work from it: macOS or Linux). `setup.sh` checks and installs both roles.

The reference setup is a Windows gaming PC as the host and a Mac as the client. You press the PC's power button. About a minute later, **pc** comes online in the Herdr app on your Mac. You open spaces on it there and run Claude Code in WSL Ubuntu. Nothing else needs touching: no Windows login, no monitor, no SSH keys. The same PC stays a normal Windows gaming machine.

```
Mac: Herdr app (Local + "pc") ──ssh over Tailscale──▶ pc = WSL Ubuntu
                                                         tailscaled (Tailscale SSH)
                                                         hc core (started over SSH, systemd user service)
                                                     Claude Code, projects in ~/
Windows host: games · Agents off/on · WSL keepalive + hang watchdog · Wi-Fi watchdog · remote shutdown/restart · weekly WSL snapshot
              Tailscale "pc-win" + OpenSSH, so you can get in when WSL is down
```

## What's in this repo

| File | Runs on | Does |
|---|---|---|
| `setup.sh` | WSL, Linux, macOS | Checks the setup and fixes whatever is missing. Safe to rerun. Installs itself as the `agent-box` command. |
| `rules/` | every machine | Package: rules for agents (`~/.claude/rules/`), `artifact-dir`, `ab-helium`, the manual `agent-orchestrator` skill, and other people's skills (pinned flake inputs) |
| `rex/` | macOS with [Rex](https://www.superlogical.com/rex) | Package: agent history and token usage in Rex (`conf.d/agents.lua`). See [Rex on the Mac](#rex-on-the-mac). |
| `host/` | hosts | Package: the dev-server rule |
| `setup/` | every machine | The network allowlist for autonomous mode; `setup.sh install` itself runs by hand (`agent-box install`) |

## Packages

A package is a folder whose `home/` mirrors `~`. The flake exports them as Nix modules, which
the [fleet](https://github.com/mikitahimpel/fleet) flake imports and pins in its
`flake.lock`:

- `homeManagerModules.default`: options `agent-box.rules.enable`, `rex.enable` and
  `host.enable` link each package's `home/` into `~` file by file (Mac: rules rex, pc: rules
  host). `agent-box.command.enable` (on by default) links `agent-box` to
  `setup.sh`. Activation does what the post-install scripts did: `rex skill setup` and the
  agent-history installer, each only when missing.
- Other people's skills are flake inputs (`emil-skills`), so `nix flake update` moves them
  like any other pin.
- The agent tools (`agent-device`, `agent-browser`, `agent-desktop`) and their skills are
  not here: fleet installs each as one Nix package, CLI and skills at the same version.

`pp` (and `pp admin`), the Proton SSH agent, `pass-cli`, the agent rules about Proton Pass
(`secrets.md`, `admin-session.md`), the Proton Pass token and the machine key on GitHub belong
to the [pp](https://github.com/mikitahimpel/pp) flake, which fleet also
takes as an input.

`setup.sh install` keeps only machine state: Tailscale, hosts, the GitHub login, and on hosts
systemd and memory limits. It runs `pp setup` for the token and the GitHub keys (see
[Secrets](#secrets-one-proton-pass-token-per-machine)). It asks for logins and tokens, so it
runs by hand (`agent-box install`), never from activation.

To change a rule or skill: a worktree of this repo, a PR, and after the merge
`nix flake update agent-box` plus a switch in fleet (see its README).

## Install

Two steps on a new machine. First the command below: it downloads agent-box, works out what the machine is, and sets up the machine state, asking only for what it can't find out (logins, tokens, a name). Then the fleet flake, which links the packages and pins agent-box (see the fleet README for the switch command).

**macOS, Linux, WSL, Raspberry Pi:**
```bash
curl -fsSL https://raw.githubusercontent.com/mikitahimpel/agent-box/main/install.sh | bash
```

**Windows** (administrator PowerShell). Installs WSL and runs the line above inside it, then sets up
Tailscale and OpenSSH on Windows so the Mac can reach it. The rest of Windows is the `pc-win`
configuration in the [fleet](https://github.com/mikitahimpel/fleet) repo (`fleet pc-win apply`
from the Mac):
```powershell
irm https://raw.githubusercontent.com/mikitahimpel/agent-box/main/install.ps1 | iex
```

Then:
- Run `claude` once on each machine to log in.
- **Tailscale admin console:** disable key expiry for each host, and set the SSH rule once (see [Tailscale](#tailscale-admin-console-once)).
- On the Mac: run the same command again after setting up a new host. It finds the host on Tailscale and adds it to hc (`hc machine add --install`, which also copies hc there), so it shows in the Herdr app.

What it decides for you:

| Question | Answer |
|---|---|
| Host or client? | macOS is a client. Linux and WSL are hosts. |
| The host's name | Its current Tailscale name. On a fresh machine, it asks once and suggests the hostname. |
| Which hosts a client connects to | Online Linux machines on your Tailscale with Tailscale SSH and agent-box installed. Logins are tried with the users your other hosts and `~/.ssh/config` use, then yours. |

Afterwards the machine has the `agent-box` command:
```bash
agent-box                  # check what's missing (changes nothing)
agent-box install          # fix
agent-box off [host]       # shut a host down remotely
agent-box restart [host]   # restart a host remotely
agent-box add user@address # set up a Linux machine on your network from the Mac, over plain SSH
```

Options override what it decides. `install` saves them to `~/.config/agent-box/config`, so you only pass them once:

| Option | Default | Meaning |
|---|---|---|
| `--role host\|client` | macOS = client, WSL/Linux = host | Which role this machine plays |
| `--host NAME` | current Tailscale name, else asked | On a host: its Tailscale name |
| `--host USER@NAME,...` | found on Tailscale | On a client: exactly these hosts, e.g. `gimpel@pc,pi@pi` |
| `--user NAME` | tried automatically | On a client: Linux user for hosts listed without `USER@` |
| `--vault NAME` | `Agents` | Proton Pass vault agents may read |
| `--token-vaults A,B,...` | described by role | Vaults to pick when creating this machine's Proton Pass token, e.g. `"Agents,Memoxia"` (see [Secrets](#secrets-one-proton-pass-token-per-machine)) |
| `--autonomous on\|off` | `off` | Claude works without permission prompts inside its sandbox (see below) |

Pass options through the one-liner with `bash -s --`, e.g. `curl … | bash -s -- --autonomous on`. The environment variables `AGENT_ROLE`, `AGENT_HOST`, `AGENT_HOSTS`, `AGENT_USER`, `PASS_VAULT` and `PASS_TOKEN_VAULTS` work too.

## What's in this repo

| File | Runs on | Does |
|---|---|---|
| `install.sh`, `install.ps1` | everywhere / Windows | The one-line installers above |
| `setup.sh` | WSL, Linux, macOS | Checks the setup and fixes whatever is missing. Installs itself as the `agent-box` command. |
| `rules/` | every machine | Package: rules for agents (`~/.claude/rules/`), `artifact-dir`, `ab-helium`, the manual `agent-orchestrator` skill, and other people's skills (pinned flake inputs) |
| `rex/` | macOS with [Rex](https://www.superlogical.com/rex) | Package: agent history and token usage in Rex (`conf.d/agents.lua`). See [Rex on the Mac](#rex-on-the-mac). |
| `host/` | hosts | Package: the dev-server rule |
| `setup/` | every machine | The network allowlist for autonomous mode; `setup.sh install` itself runs by hand (`agent-box install`) |

## The Windows PC in detail

### BIOS (once, by hand)
Gigabyte AORUS AM4:
- **Boot → Boot Option #1:** the Windows drive
- **Boot → Fast Boot:** Enabled (not "Ultra Fast")
- **Tweaker → Advanced CPU Settings → SVM Mode:** Enabled
- CSM disabled (UEFI only), so nothing waits for a key press

### What the Windows installer does
`install.ps1` sets up only what must exist before the Mac can manage Windows over SSH:
- WSL Ubuntu. If it isn't installed yet, it installs it and stops: reboot, open Ubuntu once to
  create your Linux user, then run the same command again. It then runs the Linux install
  inside WSL, restarting WSL once on the way to turn on systemd.
- **Tailscale for Windows** (winget) as `pc-win` (the WSL host's name plus `-win`), in
  unattended mode so it runs before anyone logs in. The first time, it prints a login link.
- **OpenSSH Server**: keys only, PowerShell as the shell, port 22 open only to Tailscale and
  `192.168.50.0/24`. The keys are those of every agent-box machine, taken from
  `github.com/<you>.keys` (each machine uploads its own; see [GitHub](#github)) and written to
  `C:\ProgramData\ssh\administrators_authorized_keys`, the file Windows reads for
  administrators. They come from `gh` inside WSL, so they are set once the Linux install has
  logged in to GitHub; until then it says so, and a rerun adds them.
- your Windows user and `pc-win` in `~/.config/agent-box/windows` inside WSL, so the Mac can add
  `pc-win` to its SSH config.

Everything else on Windows is fleet's `pc-win/configuration.dsc.yaml`, a WinGet configuration
(see the "pc-win" section of the fleet README): sleep never on AC, Fast Startup off, Wi-Fi
never powered off, WSL memory and swap in `.wslconfig`, Defender skipping WSL's disk and
processes, apps, and the scheduled tasks in Task Scheduler's `\fleet\` folder:
- **net watchdog** (SYSTEM, every 3 min): resets Wi-Fi if the internet is down
- **power events log** (SYSTEM, hourly): sleep, wake, shutdown and crash events to
  `C:\ProgramData\fleet\state\power-events.log`
- **WSL keepalive** (at boot and every 5 min): keeps WSL running before anyone logs in
- **WSL watchdog** (every 3 min): restarts a WSL that stops answering, and tailscaled inside it
  when it is down or offline
- **remote shutdown** (every minute): turns Windows off after `agent-box off`, or restarts it
  after `agent-box restart`
- **WSL snapshot** (weekly): `wsl --export` to `%USERPROFILE%\wsl-backups`, keeping 3
- **Agents off** and **Agents on** shortcuts on the desktop (see [Games](#games-on-the-windows-pc))

The four tasks that touch WSL run as your Windows user before anyone logs in, so Windows keeps
your password with them; fleet's `register-password-tasks.ps1` registers them and asks for it.
A task whose saved password stopped working (you changed the password, or renamed the PC) never
starts and leaves no trace but failed logons in the Security log; run that script again.

Also check these by hand:
- **BitLocker / Device Encryption:** TPM-only, no PIN.
- **Tailscale admin console:** disable key expiry for `pc-win` too.

### Getting in when WSL is down
`agent-box install` on the Mac adds `Host pc-win` with your Windows user to `~/.ssh/config` (read from the PC while WSL is up, then kept). It also checks over that connection that the keepalive, WSL watchdog, remote shutdown and net watchdog tasks exist and have started in the last 15 minutes. If not, it says which one and how to register it again.

`ssh pc-win` opens PowerShell on Windows:
```powershell
wsl --shutdown                                                  # stop a hung WSL
Start-ScheduledTask -TaskPath \fleet\ -TaskName 'WSL keepalive'   # start it again
Get-Content C:\ProgramData\fleet\state\fleet.log -Tail 30           # what the watchdogs did
Get-Content C:\ProgramData\fleet\state\power-events.log -Tail 30    # sleep, wake, shutdown, crashes
Get-WinEvent -FilterHashtable @{ LogName = 'System'; Id = 41, 42, 107, 1074, 6008 } -MaxEvents 20 |
    Format-Table TimeCreated, Id, Message -Wrap
Restart-Computer                                                # last resort
```

### Games on the Windows PC
Before a game, double-click **Agents off** on the desktop. It stops WSL and everything in it (agents, hc, CI runners) and gives its memory back to Windows. The PC then shows as offline in the Herdr app, and CI jobs for it wait in the queue.

Agents come back with **Agents on**, or by themselves the next time the PC is turned on. Claude conversations that were running can be continued with `claude --resume`.

### What the Linux install does on a host
- `/etc/wsl.conf` on WSL: systemd on, Windows drives hidden from agents
- Tailscale with **Tailscale SSH** (opens a login link the first time)
- a Rex server for your account (`~/.local/bin/rex`, started by the `rex.socket` user unit); see [Rex on hosts](#rex-on-hosts)
- what hc needs: linger, so hc's core and its terminals keep running after the last SSH login closes, and `claude` on the login shell's PATH (hc starts programs with the login environment). hc itself arrives from the Mac (`hc machine add --install`); its core runs as a systemd user service the app starts over SSH
- the user's systemd manager (`user@<uid>.service`, where hc's core, its terminals, agents and their builds run) capped at 60% (throttled) / 70% (hard limit) of memory, so they can't take the host down
- the old herdr TUI removed if an earlier agent-box installed it: its server unit, binary, `~/.config/herdr` and its Claude hook. hc and its folders are left alone
- tailscaled restarted after any crash (`Restart=always`, no start limit), protected from the OOM killer, and with more CPU and disk weight than everything else
- memory the kernel reclaims last: 256MB for tailscaled and 20% for `user.slice` (hc and the agents in its terminals). Docker containers and CI runners have none, so they are reclaimed and swapped first. For the 20% to reach hc's units, cgroup2 is remounted with `memory_recursiveprot` at boot (`agent-box-memory-protection.service`).
- **earlyoom**: when memory runs low, it kills one build or test process (`node`, `vitest`, `jest`, `workerd`, `python`, `Runner.Worker`), never tailscaled, sshd, hc (`herdr-core`) or systemd
- self-hosted GitHub runners (`gh-runner*`, `actions.runner*` services), if there are any: moved into their own slice with at most 50% of memory, 1GB of swap, and a lower CPU and disk weight than agents. These are weights, not quotas: CI uses the whole machine when it's idle, and yields when agents or hc need it. A job that needs more memory fails instead of swapping the host to a crawl (there is no MemoryHigh: throttling at it stalled jobs for an hour instead of failing them). Their units stop with `KillMode=mixed`, so a restart can't leave an orphaned listener holding the runner's GitHub session; runners already orphaned that way are restarted. It never creates or removes runners, and restarts them only when no job runs.
- a watchdog for those runners: every minute, the steps of a pull-request job older than 30 minutes are stopped, so the job fails instead of holding a runner for hours. Deploys and manual runs are never stopped (`journalctl -t agent-box-runner-watchdog`).
- Claude Code and the sandbox dependencies (`bubblewrap`, `socat`)
- GitHub: `gh`, git over SSH, and your git name and email
- `pp setup`, once fleet has brought pp and pass-cli: this machine's Proton Pass token (asked
  once) and its key on GitHub
- the rules, skills and `artifact-dir` come from the `rules` and `host` packages, which the
  fleet flake links through this repo's home-manager module; `pp` and the always-on Proton SSH
  agent (ssh uses the key in this machine's vault, `Machine <name>`, so the host keeps no
  private key on disk) come from the pp flake

On a client (the Mac) it sets up the same Claude, GitHub and Proton Pass parts (`pass-cli` and the SSH agent come from the pp flake), plus one `Host` entry per host in `~/.ssh/config` (and `<host>-win` for the Windows side of a WSL host) an hc machine per host, which the Herdr app shows, and a Rex host per host that runs a Rex server. A host must be on for the Mac to add it.

## Tailscale admin console (once)
- **Machines → each host → Disable key expiry**
- **Access controls:** make Tailscale SSH accept logins without browser re-checks. The Herdr app reconnects in the background, so `check` mode would break it:
  ```json
  "ssh": [
    { "action": "accept", "src": ["autogroup:member"], "dst": ["autogroup:self"], "users": ["autogroup:nonroot"] }
  ]
  ```
- **DNS → MagicDNS:** on (it is by default)

## Raspberry Pi (or another Linux host)

Any Linux machine can be a host that works exactly like the PC. It needs a **64-bit OS** (Raspberry Pi OS 64-bit on a Pi 3, 4 or 5); Claude Code and hc have no 32-bit ARM builds. 4 GB RAM or more is comfortable for a few agents.

Run the one-line install on it. Or, if you'd rather not touch the Pi, turn SSH on (Raspberry Pi Imager → *Enable SSH*, or `sudo raspi-config` → Interface Options → SSH) and run from the Mac:
```bash
agent-box add pi@raspberrypi.local --host pi
```
That asks for the Pi's password once, copies agent-box there, runs the host install in your terminal, then adds the Pi on the Mac. Without `--host`, the name comes from the Pi's hostname.

`agent-box off pi` and `agent-box restart pi` act on it directly; that uses `sudo` without a password, which Raspberry Pi OS allows by default.

## Daily use

| You want to | Do this |
|---|---|
| Start | Press the power button. **pc** comes online in the Herdr app in about 1–2 min. |
| Work | Open spaces on **pc** in the Herdr app on the Mac. Agents keep running when the Mac closes. |
| Stop | `agent-box off` from the Mac (Windows shuts down within ~2 min), or a short press of the power button. `agent-box off pi` for the Pi. |
| Restart | `agent-box restart` from the Mac (Windows restarts within ~2 min and comes back on its own). |
| Open an app an agent started | `http://pc:<port>` in the Mac's browser. Agents on hosts are told to bind dev servers to `0.0.0.0` and give you this URL. |
| Change rules or skills | Edit the package, merge, then `nix flake update agent-box` in fleet and switch each machine. |
| Game | **Agents off** on the PC's desktop first; **Agents on** (or the next power-on) brings them back. |
| Updates | Use **Restart** now and then for a full, clean boot. |

## Rex on the Mac

[Rex](https://www.superlogical.com/rex) is a native Mac terminal multiplexer. Each host also runs a Rex server, and the Mac adds it as a Rex host reached over SSH, so `rex -S pc new myproject` or the Rex app opens sessions on **pc** (see [Rex on hosts](#rex-on-hosts)).

The layout: a session per project, a tab per task, and extra panes in a task's tab floating and minimized. The `rex` rule (in `rules/`) tells agents to work that way and how to start a task for another agent: `rex window new` in the project's session running `claude --worktree <task>`, so Claude Code makes the worktree in `<checkout>/.claude/worktrees/`. Every machine's global git ignore lists `.claude/worktrees/`.

Everything else is Rex's own. Claude Code reports its state to Rex (Program Status Protocol), so tabs show a spinner while an agent works and **Activity** (`cmd+.`) lists the agents that are working, blocked or done. **Go to Anything** (`cmd+p`) finds an agent, **Float Pane** (`alt+cmd+enter`) and **Minimize Floating Window** (`alt+cmd+m`) handle helper panes, and Session Restore resumes Claude after a restart.

The `rex` package adds what Rex doesn't have, in `~/.config/rex/conf.d/agents.lua` (loaded by fleet's `init.lua`; `agent-history` is installed on activation when missing):

| Key | Does |
|---|---|
| `shift+cmd+h` | Search agent history (`agent-history-rex`, else `agent-history browse`) |

It is also in the command palette under **Agents**. A shortcut recorded in the app with **Change Shortcut…** overrides it.

Turn on **Remote Control** in Rex's settings (Rex Server) so a history resume can switch the app to the resumed session. Keys work without it.

### Rex on hosts

On a host, `agent-box install` installs Rex's Linux server for your account only (`curl … install.sh | sh -s -- --user --channel preview`, no sudo) into `~/.local/bin/rex`, and `rex server install` enables the `rex.socket` user unit, so the server starts on the first connection and keeps running after logout (linger). It needs no port: the Mac connects over the same SSH as hc.

On the Mac, `agent-box install` adds each host that has a Rex server with `rex hosts add <host> ssh://<user>@<host>`. Then:

```sh
rex -S pc ls
rex -S pc new myproject
```

hc and the Herdr app keep working beside it, so you can move over gradually. Rex on Linux is still in testing.

## Autonomous mode

`agent-box install --autonomous on` lets Claude work without stopping for approval, on any machine and OS. It's saved, so later runs keep it on. It merges this into `~/.claude/settings.json`, leaving your other settings alone and keeping a backup in `settings.json.bak`:

- **Sandbox on:** Bash commands run inside Claude's sandbox (bubblewrap on Linux/WSL, built in on macOS) and need no approval.
- **No escape:** commands can't fall back to running outside the sandbox, and Claude refuses to start if the sandbox is unavailable instead of silently running without it.
- **Edits auto-approved:** file edits don't ask (`acceptEdits`).
- **Network allowlist:** sandboxed commands may reach the hosts in [setup/allowed-domains.txt](setup/allowed-domains.txt) (GitHub, npm, PyPI, crates, Go, Proton) without asking. Any other host still prompts once, so add the ones you need to the file, merge, update the fleet flake, and run `agent-box install`.

`--autonomous off` stops managing these settings but doesn't remove them. Undo with `/sandbox` inside Claude or by restoring `settings.json.bak`.

## GitHub

Every machine pushes over SSH with its own key, kept in its Proton Pass vault `Machine <name>`
and served by the Proton SSH agent of the [pp](https://github.com/mikitahimpel/pp) flake. No
machine keeps a private key on disk. Each part is checked first and left alone if it already
works:

1. `gh` installed and logged in (`gh auth login`, browser or device code).
2. `pp setup` puts the machine key on GitHub for SSH and as a signing key, and writes
   `~/.config/git/allowed_signers` (see the pp README). On a new machine the agent arrives with
   fleet, which brings pp: until then this step waits, and gh clones over HTTPS.
3. `gh` set to use SSH for git, once SSH works, so `gh repo clone` gives SSH remotes.
4. `git config --global user.name` and `user.email`, only if unset: your GitHub name and your
   `…@users.noreply.github.com` address.

git's signing settings come from pp's `pp.gitSigning`, included from git's global config
(fleet does that per machine).

## Secrets: one Proton Pass token per machine

Each machine has exactly one Proton Pass login, shared by `pp` and every project tool that
reads secrets (for example memoxia's `memoxia-secrets`): one scoped token per machine, and
pass-cli's default session. `pp`, the token, which vaults it covers and how to replace it are
in the [pp README](https://github.com/mikitahimpel/pp#the-token). `agent-box install` runs
`pp setup`, passing `--vault`, `--token-vaults` and, on a host, `--no-release-vaults` for the
hint it prints when it asks for the token.

What agent-box itself adds: pass-cli encrypts its session with a local key, which on Linux it
keeps in the kernel keyring by default. That keyring is separate for every login session, so hc
terminals and SSH logins would fight over the one session (`file is not a database`).
agent-box sets `PROTON_PASS_KEY_PROVIDER=fs` in the login profile (pp sets it too), so
pass-cli keeps the key in a file instead. macOS keeps the Keychain.

Agents use it like this (pp's `secrets.md` rule in `~/.claude/rules/` tells them to):
```bash
# .env
API_KEY=pass://Agents/<item>/<field>

pp run --env-file .env -- npm test
```

## Restoring WSL from a snapshot

If an agent breaks the Ubuntu install, in PowerShell:
```powershell
wsl --unregister Ubuntu                      # deletes the broken install
wsl --import Ubuntu $env:USERPROFILE\wsl\Ubuntu $env:USERPROFILE\wsl-backups\Ubuntu-<date>.tar
```
Then set your default user again in WSL (`/etc/wsl.conf` → `[user]` `default=<you>`) and run `wsl --shutdown`. The snapshot includes everything in Ubuntu: projects, tokens and logins.

## Acceptance test

Repeat 5–10 times: shut the PC down, press the power button, don't touch it. It passes if **pc** comes online in the Herdr app on your Mac every time and you can open a space on it and run `claude`.

If it doesn't come online:
1. `ssh pc-win`: is Windows up? Read `fleet.log` and `power-events.log` (see [Getting in when WSL is down](#getting-in-when-wsl-is-down)), and check that the `WSL keepalive` task is running.
2. Inside WSL: `agent-box` (check mode) and `hc server status`
3. On the Mac: `hc machine ls` and `ssh pc true`

## Known limits

- `install.ps1` is written for Windows PowerShell 5.1; this version (bootstrap only) hasn't run on a fresh machine yet. Read its output before trusting it.
- Host discovery logs in to each new Linux peer with Tailscale SSH to look for agent-box. A peer whose user isn't among the tried ones is skipped; add it with `--host user@name`.
- If you change your Windows password, run fleet's `register-password-tasks.ps1` again; the tasks with the old one stop starting.
- The weekly `wsl --export` of the running distro failed on the PC in November 2026 (Last Run Result 1; the newest snapshot is from 2026-10-25). Snapshots are full copies of Ubuntu, about 5 GB each.
- Sleep when idle and Wake-on-LAN over Wi-Fi were dropped when Windows moved to fleet: they were off and never verified. `agent-box _busy` stays for a future idle-sleep task.
