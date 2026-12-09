# agent-box-tools: installs each agent tool's CLI (from npm) and its Claude skills (from the
# GitHub release with the same version) as one unit, in $AGENT_BOX_TOOLS_ROOT/<tool>/<version>.
# The links in ~/.local/bin and ~/.claude/skills point through <tool>/current, so swapping
# that one link moves the CLI and its skills together. A version becomes current only once
# its CLI reports that version and every skill is in place; when any step fails, current
# stays where it was.
#
# $AGENT_BOX_TOOLS lists the tools, one per line: <tool> <npm package> <GitHub repo> <cli>
# <skill>... Every repo tags its releases v<version>.
#
# Runs on each home-manager switch and daily from launchd; `agent-box-tools` runs it by hand.

set -euo pipefail

tools_file="${AGENT_BOX_TOOLS:?the file that lists the tools}"
root="${AGENT_BOX_TOOLS_ROOT:?the folder the versions go in}"
bin_dir="$HOME/.local/bin"

# A switch waits for this script, so a dead network must fail it in about a minute, not
# after npm's default retries.
export npm_config_fetch_retries=1
export npm_config_fetch_timeout=60000
download_timeout_seconds=300

log() {
  echo "agent-box-tools: $*"
}

current_version() {
  local link="$root/$1/current"
  if [ -L "$link" ]; then
    readlink "$link"
  fi
}

# install_cli <dir> <npm package> <version>
install_cli() {
  npm install --prefix "$1" --no-audit --no-fund --loglevel=error "$2@$3"
}

# install_skills <dir> <repo> <version> <skill>...: each skill folder whole, references and all.
install_skills() {
  local dir=$1 repo=$2 version=$3
  shift 3
  local source
  source="$work/$(basename "$(dirname "$dir")")-source"
  local url="https://codeload.github.com/$repo/tar.gz/refs/tags/v$version"
  mkdir -p "$source" "$dir/skills" || return 1
  curl -fsSL --max-time "$download_timeout_seconds" "$url" \
    | tar -xz -C "$source" --strip-components=1 --wildcards '*/skills/*' || return 1
  local skill
  for skill in "$@"; do
    cp -R "$source/skills/$skill" "$dir/skills/" || return 1
  done
}

# check_pair <dir> <cli> <version> <skill>...
check_pair() {
  local dir=$1 cli=$2 version=$3
  shift 3
  local output
  output=$("$dir/node_modules/.bin/$cli" --version) || return 1
  # Prints "1.4.0" or "agent-desktop 1.4.0": the version is the last word of the first line.
  local first_line=${output%%$'\n'*}
  local reported=${first_line##* }
  if [ "${reported#v}" != "$version" ]; then
    log "$cli --version says '$first_line', expected $version"
    return 1
  fi
  local skill
  for skill in "$@"; do
    if [ ! -f "$dir/skills/$skill/SKILL.md" ]; then
      log "$skill/SKILL.md is missing at v$version"
      return 1
    fi
  done
}

# make_current <tool> <version>: rename(2) over the old link, so no reader sees it missing.
make_current() {
  local tool_dir="$root/$1"
  ln -sfn "$2" "$tool_dir/current.new" || return 1
  mv -T "$tool_dir/current.new" "$tool_dir/current"
}

# remove_old_versions <tool> <keep>...: the previous version stays, so a CLI process
# started from it (agent-device's daemon) keeps its files until the next update.
remove_old_versions() {
  local tool_dir="$root/$1"
  shift
  local dir name
  for dir in "$tool_dir"/*/; do
    name=$(basename "$dir")
    if [ "$name" = current ] || [[ " $* " == *" $name "* ]]; then
      continue
    fi
    rm -rf "$dir"
  done
}

# update_tool <tool> <npm package> <repo> <cli> <skill>...
update_tool() {
  local tool=$1 package=$2 repo=$3 cli=$4
  shift 4
  local newest current dir
  newest=$(npm view "$package" version) || return 1
  # An empty answer would make $dir below the tool's own folder.
  if [ -z "$newest" ]; then
    log "npm gave no version for $package"
    return 1
  fi
  current=$(current_version "$tool")
  if [ "$newest" = "$current" ]; then
    log "$tool $current is the newest"
    return 0
  fi
  log "$tool ${current:-not installed} -> $newest"
  dir="$root/$tool/$newest"
  # Never the current version (checked above): a leftover of a failed earlier try.
  rm -rf "$dir"
  mkdir -p "$dir" || return 1
  if ! install_cli "$dir" "$package" "$newest" \
    || ! install_skills "$dir" "$repo" "$newest" "$@" \
    || ! check_pair "$dir" "$cli" "$newest" "$@" \
    || ! make_current "$tool" "$newest"; then
    rm -rf "$dir"
    return 1
  fi
  remove_old_versions "$tool" "$newest" "$current"
}

# remove_old_global <npm package> <cli>: a global npm install of the same CLI (fnm's bin
# comes before ~/.local/bin on PATH) goes once ~/.local/bin/<cli> leads to a current version.
remove_old_global() {
  local package=$1 cli=$2
  local target
  target=$(readlink -f "$bin_dir/$cli" 2>/dev/null) || return 0
  if [[ "$target" != "$(readlink -f "$root")"/* ]] || [ ! -e "$target" ]; then
    return 0
  fi
  if npm ls -g --depth 0 "$package" >/dev/null 2>&1; then
    log "removing the global npm $package, which would hide $bin_dir/$cli"
    npm uninstall -g --loglevel=error "$package"
  fi
}

main() {
  mkdir -p "$root"
  # The switch and the daily run can overlap; the second one leaves.
  exec 9>"$root/.lock"
  if ! flock -n 9; then
    log "another run is updating the tools"
    return 0
  fi
  work=$(mktemp -d)
  trap 'rm -rf "$work"' EXIT

  local status=0 tool package repo cli skills
  local -a skill_list
  # npm reads stdin, so the list comes in on fd 3.
  while read -r tool package repo cli skills <&3; do
    [ -n "$tool" ] || continue
    read -ra skill_list <<<"$skills"
    if ! update_tool "$tool" "$package" "$repo" "$cli" "${skill_list[@]}"; then
      log "updating $tool failed; $tool $(current_version "$tool") stays"
      status=1
    fi
    remove_old_global "$package" "$cli" || status=1
  done 3<"$tools_file"
  return "$status"
}

main
