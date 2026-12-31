{
  config,
  lib,
  pkgs,
  ...
}:

let
  tokenPath = "${config.xdg.dataHome}/helium-devtools/token";
in
{
  home.packages = [ pkgs.helium-devtools ];

  home.activation.heliumDevtoolsToken = lib.hm.dag.entryAfter [ "writeBoundary" "linkGeneration" ] ''
    dir="${config.xdg.dataHome}/helium-devtools"
    mkdir -p "$dir"
    chmod 700 "$dir"
    if [ ! -f "$dir/token" ]; then
      ${pkgs.openssl}/bin/openssl rand -hex 32 > "$dir/token"
      chmod 600 "$dir/token"
    fi
    # Persist helium://inspect remote debugging across rebuilds. No-op
    # while Helium holds SingletonLock (next launch seeds via wrapper).
    ${pkgs.helium-devtools}/bin/helium-devtools-seed-remote-debugging \
      --user-data-dir "${config.xdg.configHome}/net.imput.helium" || true
  '';

  systemd.user.services.helium-devtools = {
    Unit = {
      Description = "Helium DevTools MCP (extension bridge + CDP shim)";
      After = [ "default.target" ];
    };
    Service = {
      ExecStart = "${pkgs.helium-devtools}/bin/helium-devtools";
      Restart = "on-failure";
      RestartSec = 2;
      MemoryAccounting = true;
      MemoryHigh = "160M";
      MemoryMax = "220M";
      Environment = [
        "HELIUM_DEVTOOLS_TOKEN_FILE=${tokenPath}"
        "HELIUM_USER_DATA_DIR=%h/.config/net.imput.helium"
      ];
    };
    Install.WantedBy = [ "default.target" ];
  };
}
