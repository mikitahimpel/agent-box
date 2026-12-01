{
  description = "agent-box: rules, skills and tools for coding agents, as Nix modules";

  inputs = {
    # Other people's skills, pinned here instead of `npx skills add`.
    emil-skills = {
      url = "github:emilkowalski/skills";
      flake = false;
    };
    agent-device = {
      url = "github:callstack/agent-device";
      flake = false;
    };
    # pass-cli from Proton's tap: signed by Proton AG, so the Keychain keeps trusting it
    # across upgrades. homebrew-core's build is ad-hoc signed and loops Keychain prompts.
    homebrew-protonpass = {
      url = "github:protonpass/homebrew-tap";
      flake = false;
    };
  };

  outputs = inputs@{ self, ... }: {
    # Files in ~, the Claude skills and the setup that used to be post-install scripts.
    homeManagerModules.default = import ./nix/home.nix { inherit self inputs; };
    # The Mac's Homebrew dependencies. Needs nix-darwin's homebrew module and nix-homebrew.
    darwinModules.default = import ./nix/darwin.nix { inherit inputs; };
  };
}
