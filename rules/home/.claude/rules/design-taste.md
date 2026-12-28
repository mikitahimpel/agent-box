## Design taste
Add a line only when a correction states a general principle that applies to other projects, with
no project names, product details or story. Project-specific notes go in that project's CLAUDE.md.
In a worktree of agent-box, `rules/home/.claude/rules/design-taste.md`, through a PR.
- No AI/SaaS palette: no purple or violet gradients, no cyan→navy→purple mesh.
- No orange→amber gradients, gradient text, glowing borders or a "wallpaper" glow behind mockups
  either. They read as AI slop. Use flat colour, real texture and the product's own shapes.
- Offer calm directions first: monochrome, one hue, warm or off-white.
- Native apps use the platform's system font, controls and presentation unless the user asks
  otherwise. Sheets, menus and dialogs keep the system dimming, never a custom dark overlay.
- For motion and interaction polish, use the skills `emil-design-eng`, `apple-design` and the
  animation skills.
- A control must look like a control: never a tappable value as plain text on the page
  background. On iOS 26+ draw it as a Liquid Glass button or capsule, like the app's other
  floating controls.
- Standard controls (close, profile) keep one size and style on every screen and sheet. Controls
  side by side share one radius.
- Don't fake OS chrome in a mockup (a drawn Dock, icons): a window, the menu bar and a desktop
  picture are enough to say "Mac".
- A sheet flow (game, quiz, wizard) uses the system Back in the bar, keeps its main action at
  the bottom and its secondary one quieter, never leaves content floating at the top over an
  empty screen, and confirms with the system dialog, Cancel included.
- A feature's entry card carries a picture or icon of its own, never just text and a button.
- Give taps that choose, commit, succeed or fail a haptic.
- Walk every new screen on a device or Simulator before it ships to the user.
- Loading, error, empty and offline states come from one shared set of components with a level
  for each place: whole screen, section or card, end of a list, inline. A state sits inside the
  surface its content would fill (a card in a feed of cards), says what happened in plain words
  and offers its action as a real control; never bare text and a small button on the background.
- Content that is often missing (an item without a picture) gets a finished, permanent look, not a
  "missing" icon that reads as temporary, and never a glyph, letter or figurative stand-in. Where
  the picture would be large (a feed or detail card), lay the item out without it, text first;
  don't fill the space with a decorative gradient. A small slot in a grid may take an abstract
  cover in the product's palette. Keep its action off the centre.
- A horizontal carousel scrolls across the whole screen: cards rest on the content column but slide
  to the real screen edge, never clipped by an invisible inner boundary.
- Search appears when the user asks for it (native search in the navigation bar, pull down to
  reveal), not as a permanent input.
- Never let a system permission or download prompt appear during normal use; check availability
  first and offer it only from an explicit setting.
