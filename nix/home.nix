# home-manager module of agent-box. Each package folder (rules, rex, host) is turned on
# with its own option; its home/ is linked into ~ file by file. The machine state
# (Tailscale, hosts, the GitHub login) stays in setup.sh: run `agent-box install`. pp, the
# Proton SSH agent and the Proton Pass token belong to the pp flake.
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

  # Agent tools whose CLI comes from npm and whose skills come from the same release on
  # GitHub, on the Mac only. agent-box-tools installs both at the newest version, as one
  # unit (see agent-box-tools.sh).
  agentTools = {
    agent-device = {
      npm = "agent-device";
      repo = "callstack/agent-device";
      cli = "agent-device";
      skills = [ "agent-device" "ios-simulator" ];
    };
    agent-browser = {
      npm = "agent-browser";
      repo = "vercel-labs/agent-browser";
      cli = "agent-browser";
      # A stub: the CLI serves the rest of the guide (`agent-browser skills get core`).
      skills = [ "agent-browser" ];
    };
    agent-desktop = {
      npm = "agent-desktop";
      repo = "vercel-labs/agent-desktop";
      cli = "agent-desktop";
      # The skills its npm postinstall offers on macOS.
      skills = [ "agent-desktop" "agent-desktop-macos" ];
    };
  };
  toolsRoot = "${config.home.homeDirectory}/.local/share/agent-box/tools";

  toolsFile = pkgs.writeText "agent-box-tools.txt" (lib.concatStrings (lib.mapAttrsToList
    (tool: spec: "${tool} ${spec.npm} ${spec.repo} ${spec.cli} ${toString spec.skills}\n")
    agentTools));

  agentBoxTools = pkgs.writeShellApplication {
    name = "agent-box-tools";
    # npm and node come from fnm (userPath), the rest from here.
    runtimeInputs = [ pkgs.coreutils pkgs.curl pkgs.gnutar pkgs.gzip pkgs.flock ];
    runtimeEnv = {
      AGENT_BOX_TOOLS = toolsFile;
      AGENT_BOX_TOOLS_ROOT = toolsRoot;
    };
    text = builtins.readFile ./agent-box-tools.sh;
  };

  # Links that never change: they lead through <tool>/current, which agent-box-tools swaps.
  # Until a first install succeeds they lead nowhere, so there is no CLI and no skill.
  toolLinks = tool: spec:
    let
      current = "${toolsRoot}/${tool}/current";
      link = path: target: lib.nameValuePair path {
        source = config.lib.file.mkOutOfStoreSymlink target;
      };
      skillLink = skill: link ".claude/skills/${skill}" "${current}/skills/${skill}";
    in
    lib.listToAttrs ([ (link ".local/bin/${spec.cli}" "${current}/node_modules/.bin/${spec.cli}") ]
      ++ map skillLink spec.skills);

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
        (lib.mkIf isDarwin (lib.mkMerge (lib.mapAttrsToList toolLinks agentTools)))
      ];

      home.packages = lib.mkIf isDarwin [ agentBoxTools ];

      # The agent tools at their newest release, after the links exist so it can see which
      # old global npm installs they replace. Offline, the installed versions stay and the
      # switch goes on.
      home.activation.agentBoxTools = lib.mkIf isDarwin
        (lib.hm.dag.entryAfter [ "linkGeneration" ] ''
          # A subshell, so this PATH doesn't leak into home-manager's later steps.
          (
            export PATH="${userPath}"
            if ! command -v npm >/dev/null; then
              echo "agent-box: no npm from fnm yet; the agent tools come on the next switch"
            else
              run ${lib.getExe agentBoxTools} \
                || echo "agent-box: updating the agent tools failed; the installed ones stay"
            fi
          )
        '');

      # The same update every day, so new releases arrive without a switch.
      launchd.agents.agent-box-tools = lib.mkIf isDarwin {
        enable = true;
        config = {
          ProgramArguments = [ (lib.getExe agentBoxTools) ];
          EnvironmentVariables.PATH = userPath;
          # Missed while the Mac sleeps, it runs on wake.
          StartCalendarInterval = [{ Hour = 9; Minute = 0; }];
          StandardOutPath = "${config.home.homeDirectory}/Library/Logs/agent-box-tools.log";
          StandardErrorPath = "${config.home.homeDirectory}/Library/Logs/agent-box-tools.log";
        };
      };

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

    (lib.mkIf cfg.rex.enable {
      home.file = packageFiles "rex";

      # The tool the Rex history key opens: agent-history.
      # It updates itself, so it is installed only when missing.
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
          install_unless_present agent-history \
            https://raw.githubusercontent.com/mikitahimpel/wayback/main/install.sh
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
