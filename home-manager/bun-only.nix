{ config, pkgs, ... }:

let
  home = config.home.homeDirectory;
  bunBinary = "${home}/.bun/bin/bun";
  guardScript = pkgs.writeText "bun-guard.ts" (builtins.readFile ./bun-guard/guard.ts);
  launcher = pkgs.writeShellScript "bun-only-launch" ''
    tool="$(basename "$0")"
    exec ${bunBinary} ${guardScript} "$tool" "$@"
  '';
  # Shadow npm-family binaries from the NixOS system profile. This package
  # lands in the user profile, which precedes /run/current-system/sw/bin in
  # PATH. Each blocked command is a symlink to the same launcher; the guard
  # prints a machine-readable JSON error naming the bun/bunx replacement.
  # `node`/`nodejs` are symlinked straight to Bun instead: Node commands run
  # under Bun (including shebang scripts and tools that spawn `node`), which
  # is what argent's tool-server needs.
  guardPackage = pkgs.runCommand "bun-only-guard-2" { } ''
    mkdir -p $out/bin $out/libexec
    cp ${launcher} $out/libexec/bun-only-launch
    ln -s ${bunBinary} $out/bin/node
    ln -s ${bunBinary} $out/bin/nodejs
    for command in npm npx pnpm pnpx yarn yarnpkg corepack; do
      ln -s $out/libexec/bun-only-launch $out/bin/$command
    done
  '';
in
{
  home.packages = [ guardPackage ];

  # ~/.local/bin precedes the Nix profile in PATH, so override the old guard
  # links there too: node/nodejs point directly at ~/.bun/bin/bun. `force`
  # lets activation replace the stale pre-Home-Manager guard symlinks.
  home.file.".local/bin/node" = {
    source = config.lib.file.mkOutOfStoreSymlink bunBinary;
    force = true;
  };
  home.file.".local/bin/nodejs" = {
    source = config.lib.file.mkOutOfStoreSymlink bunBinary;
    force = true;
  };
}
