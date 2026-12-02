## Admin session (user only)
- The shared Proton Pass session is the agent session. It is scoped to the "Agents" vault.
- A second Proton Pass session in `~/.config/proton-pass-admin` belongs to the user.
  It reaches the "Admin" vault (SSH keys, root logins, full-rights API tokens, recovery codes).
- Never use, read or point PROTON_PASS_SESSION_DIR at the admin session, and never read the
  Admin vault.
- When a step needs the admin session, write the command out and ask the user to run it
  with `! PROTON_PASS_SESSION_DIR=~/.config/proton-pass-admin pass-cli ...`.
- Admin SSH keys live in their own ssh-agent (`~/.ssh/admin-agent.sock`), not the macOS one
  and not the Proton agent. The user loads them with `admin-keys`; every use asks for
  confirmation and they expire after an hour. Hosts that need them (`router`, `coolify`) point
  there in `~/.ssh/config.d/10-admin.conf`. Never approve, bypass or reload them on the user's
  behalf.
