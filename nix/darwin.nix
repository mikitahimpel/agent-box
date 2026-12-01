# nix-darwin module: what the pp package needs from Homebrew on a Mac.
{ inputs }:
{ ... }:
{
  # nix-homebrew pins the tap to this flake's lock; homebrew installs the formula.
  nix-homebrew.taps."protonpass/homebrew-tap" = inputs.homebrew-protonpass;
  homebrew.brews = [ "protonpass/tap/pass-cli" ];
}
