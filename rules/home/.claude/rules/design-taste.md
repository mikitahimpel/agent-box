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
- Content that is often missing (a word without a picture) gets a finished, permanent look, not a
  "missing" icon that reads as temporary: an abstract cover in the product's palette (soft warm
  gradients), never a glyph, letter or figurative stand-in. Keep its action off the centre.
- A horizontal carousel scrolls across the whole screen: cards rest on the content column but slide
  to the real screen edge, never clipped by an invisible inner boundary.
- A close (X) button has the same size and style as the app's other standard controls (the
  profile button), on every screen and sheet.
- A search field appears when the user asks for it (native search in the navigation bar, pull
  down to reveal), not as a permanent input.
- Never let a system download prompt (e.g. iOS Translation language packs) appear during normal
  use; check availability first and offer downloads only from an explicit setting.
- Sheets, menus and dialogs use the system presentation and its own dimming; never draw a custom
  dark overlay behind a modal.
- Store screenshots sell with the product's own character (Memoxia: the mascot) and benefit
  headlines in plain words, not feature names on a flat colour field with a lifted UI element.
