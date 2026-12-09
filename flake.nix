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
    # Pinned to the tag of the CLI that fleet installs (agent-browser from nixpkgs,
    # agent-desktop from npm), so a skill never describes commands the CLI lacks. Move each
    # tag when its CLI moves.
    agent-browser = {
      url = "github:vercel-labs/agent-browser/v0.41.1";
      flake = false;
    };
    agent-desktop = {
      url = "github:vercel-labs/agent-desktop/v1.4.0";
      flake = false;
    };
  };

  outputs = inputs@{ self, ... }: {
    # Files in ~, the Claude skills and the setup that used to be post-install scripts.
    homeManagerModules.default = import ./nix/home.nix { inherit self inputs; };
  };
}
