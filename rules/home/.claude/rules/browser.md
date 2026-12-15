## Browser
Two modes, both through `agent-browser` (skill `agent-browser`):
- Clean: plain `agent-browser` in its own named session, headless. For looking at a page,
  testing, screenshots. This is the default.
- The user's sessions: `ab-helium <agent-browser command>` runs the same commands inside
  the user's running Helium, with their logins. Use it only when the task needs their
  accounts or the result should appear on their screen. Mac only, so it runs on the client.
- Open your own tab (`ab-helium tab new <url>`), close it when done, and never close a tab
  you did not open. End with `ab-helium close`.
- Never point `agent-browser` at Helium yourself (`--cdp`, `--auto-connect`): every
  connection makes Helium ask the user to Allow, so use the one shared session of `ab-helium`.
- If `ab-helium` fails or Helium shows the Allow prompt, tell the user. Do not retry in a
  loop: each retry opens another prompt.
- `state save` from Helium returns the cookies of the whole browser. Keep only the domain you
  need, store the file with mode 600 outside any repo, and delete it when done.
