{
  kitty,
  fetchFromGitHub,
  buildGo126Module,
}:
# Use the new release until nixpkgs catches up.
kitty.overrideAttrs (finalAttrs: _: {
  version = "0.50.0";

  src = fetchFromGitHub {
    owner = "kovidgoyal";
    repo = "kitty";
    tag = "v${finalAttrs.version}";
    hash = "sha256-CSSjL931OLZ9wwz9E3rAfMcm+TpczVJzJh9MPfuKmVU=";
  };

  goModules =
    (buildGo126Module {
      pname = "kitty-go-modules";
      inherit (finalAttrs) src version;
      vendorHash = "sha256-Oo5ehjdq4HcTxZcKi/rwz8dDZYGxdSS8cqIkbdLBrb8=";
    }).goModules;
})
