## Design taste
Add a line each time the user corrects a design: in a worktree of agent-box,
`rules/home/.claude/rules/design-taste.md`, through a PR.
- No AI/SaaS palette: no purple or violet gradients, no cyan→navy→purple mesh.
- Offer calm directions first: monochrome, one hue, warm or off-white.
- Native apps use the platform's system font and controls unless the user asks otherwise.
- For motion and interaction polish, use the skills `emil-design-eng`, `apple-design` and the
  animation skills.
- A control must look like a control: never a tappable value as plain text on the page
  background. On iOS 26+ draw it as a Liquid Glass button or capsule, like the app's other
  floating controls.
- Warm brands too: no orange→amber gradients, gradient text, glowing borders or a "wallpaper"
  glow behind mockups. They read as AI slop. Use flat colour, real texture and the product's
  own shapes (on Warmbuild, the pixel squares).
- Don't fake OS chrome in a mockup (a drawn Dock, icons): a window, the menu bar and a desktop
  picture are enough to say "Mac".
- Controls side by side share one radius (a field and its button).
- A sheet flow (game, quiz, wizard) uses the system Back in the bar, keeps its main action at
  the bottom and its secondary one quieter, never leaves content floating at the top over an
  empty screen, and confirms with the system dialog, Cancel included.
- A feature's entry card carries a picture or icon of its own, never just text and a button.
- Give taps that choose, commit, succeed or fail a haptic.
- Walk every new screen on a device or Simulator before it ships to the user.
