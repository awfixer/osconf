{ ... }:

{
  # Flatpak for Cohesion (Spotify web client wrapper).
  # The remote must be declared — NixOS installs `packages` via a boot-time
  # systemd service that fails silently per-package when a remote is missing.
  services.flatpak = {
    enable = true;

    remotes = [
      {
        name = "flathub";
        location = "https://dl.flathub.org/repo/flathub.flatpakrepo";
      }
    ];

    # Attribute form (appId + origin), NOT "remote:appId" strings: flatpak 1.18
    # rejects ids containing ":" ("Name can't contain :"), which crashed
    # flatpak-managed-install.service on every activation.
    packages = [
      { appId = "io.github.brunofin.Cohesion"; origin = "flathub"; }
    ];
  };
}
