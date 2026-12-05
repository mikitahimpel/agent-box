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
  };

  outputs = inputs@{ self, ... }: {
    # Files in ~, the Claude skills and the setup that used to be post-install scripts.
    homeManagerModules.default = import ./nix/home.nix { inherit self inputs; };
  };
}
