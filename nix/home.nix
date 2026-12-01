# home-manager module of agent-box. Each package folder (rules, pp, rex, host) is turned on
# with its own option; its home/ is linked into ~ file by file. The machine state (Proton
# Pass token, Tailscale, SSH agent, GitHub) stays in setup.sh: run `agent-box install`.
{ self, inputs }:
{ config, lib, pkgs, ... }:
let
  cfg = config.agent-box;
  isDarwin = pkgs.stdenv.hostPlatform.isDarwin;

  # Every file under <package>/home, linked to the same path under ~. Folders stay real, so
  # other packages and programs can put their own files next to these.
  packageFiles = package:
    let
      root = "${self}/${package}/home";
      # An attribute name can't refer to a store path, so the name drops the string context.
      relative = file:
        builtins.unsafeDiscardStringContext (lib.removePrefix "${root}/" (toString file));
      link = file: lib.nameValuePair (relative file) { source = file; };
    in
    lib.listToAttrs (map link (lib.filesystem.listFilesRecursive root));

  # Skills from another repo's skills/<name> folders, one link per skill.
  skillsFrom = source: names:
    let
      link = name: lib.nameValuePair ".claude/skills/${name}" {
        source = "${source}/skills/${name}";
      };
    in
    lib.listToAttrs (map link names);

  emilSkills = [
    "animation-vocabulary"
    "apple-design"
    "emil-design-eng"
    "find-animation-opportunities"
    "improve-animations"
    "review-animations"
  ];
  agentDeviceSkills = [ "agent-device" "ios-simulator" ];

  # Activation starts with an empty PATH. These steps call tools the user installed outside
  # Nix (Rex, fnm's Node, curl installers), so they search the usual places for them.
  userPath = lib.concatStringsSep ":" [
    "${config.home.homeDirectory}/.local/bin"
    "${config.home.homeDirectory}/.local/share/fnm/aliases/default/bin"
    "/etc/profiles/per-user/${config.home.username}/bin"
    "/run/current-system/sw/bin"
    "${config.home.homeDirectory}/.nix-profile/bin"
    "/opt/homebrew/bin"
    "/usr/local/bin"
    "/usr/bin"
    "/bin"
  ];
in
{
  options.agent-box = {
    rules.enable = lib.mkEnableOption "rules and skills for agents, and artifact-dir";
    pp.enable = lib.mkEnableOption "pp and the SSH config for the Proton SSH agent";
    rex.enable = lib.mkEnableOption "agent history and token usage keys in Rex (macOS)";
    host.enable = lib.mkEnableOption "the rules for a host that runs agents";
    command.enable = lib.mkEnableOption "the agent-box command (setup.sh)" // {
      default = true;
    };
  };

  config = lib.mkMerge [
    (lib.mkIf cfg.rules.enable {
      home.file = lib.mkMerge [
        (packageFiles "rules")
        (skillsFrom inputs.emil-skills emilSkills)
        (lib.mkIf isDarwin (skillsFrom inputs.agent-device agentDeviceSkills))
      ];

      # The CLI behind the agent-device skills, under fnm's default Node. Skipped when it is
      # there already or when there is no Node yet; a failure only warns.
      home.activation.agentBoxAgentDevice = lib.mkIf isDarwin
        (lib.hm.dag.entryAfter [ "writeBoundary" ] ''
          # A subshell, so this PATH doesn't leak into home-manager's later steps.
          (
            export PATH="${userPath}"
            if ! command -v npm >/dev/null; then
              echo "agent-box: no npm from fnm yet; agent-device is installed on the next switch"
            elif ! npm ls -g --depth 0 agent-device >/dev/null 2>&1; then
              run npm install -g --silent agent-device \
                || echo "agent-box: npm install -g agent-device failed"
            fi
          )
        '');

      # Rex's own skill (~/.claude/skills/rex). Rex writes it; rerunning only refreshes it.
      home.activation.agentBoxRexSkill = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
        # A subshell, so this PATH doesn't leak into home-manager's later steps.
        (
          export PATH="${userPath}"
          if command -v rex >/dev/null; then
            run rex skill setup || echo "agent-box: rex skill setup failed"
          fi
        )
      '';
    })

    (lib.mkIf cfg.pp.enable {
      home.file = packageFiles "pp";
    })

    (lib.mkIf cfg.rex.enable {
      home.file = packageFiles "rex";

      # The tools the Rex keys open: herdr (for its agent-tokens plugin) and agent-history.
      # They update themselves, so each is installed only when missing.
      home.activation.agentBoxRexTools = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
        # A subshell, so this PATH doesn't leak into home-manager's later steps.
        (
          export PATH="${userPath}"
          install_unless_present() {
            if ! command -v "$1" >/dev/null; then
              echo "agent-box: installing $1"
              curl -fsSL "$2" | sh || echo "agent-box: installing $1 failed"
            fi
          }
          install_unless_present herdr https://herdr.dev/install.sh
          install_unless_present agent-history \
            https://raw.githubusercontent.com/mikitahimpel/wayback/main/install.sh
          if ! command -v agent-tokens >/dev/null && command -v herdr >/dev/null; then
            herdr plugin install mikitahimpel/herdr-agent-tokens \
              || echo "agent-box: herdr plugin install agent-tokens failed"
          fi
        )
      '';
    })

    (lib.mkIf cfg.host.enable {
      home.file = packageFiles "host";
    })

    (lib.mkIf cfg.command.enable {
      # Linked to setup.sh inside the whole source, so it finds setup/allowed-domains.txt.
      home.file.".local/bin/agent-box".source = "${self}/setup.sh";
    })
  ];
}
