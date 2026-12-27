{ config, lib, pkgs, ... }:

let
  # 1Password extension ID from Chrome Web Store
  # https://chrome.google.com/webstore/detail/1password---password-mana/aeblfdkhhhdcdjpifhhbdiojplfjncoa
  onePasswordExtId = "aeblfdkhhhdcdjpifhhbdiojplfjncoa";
in
{
  # Helium integration (custom_allowed_browsers + NMH) lives in ./1password.nix.
  # programs.chromium.extensions only applies to NixOS chromium, not Helium.
  programs.chromium = {
    enable = true;
    extensions = [ onePasswordExtId ];
    # Helium reads /etc/chromium/policies too. It does not expose custom
    # secure DNS in its settings, and Chromium's DoH template policy requires
    # an https:// URL template (a bare hostname is rejected).
    extraOpts = {
      DnsOverHttpsMode = "secure";
      DnsOverHttpsTemplates = "https://dns.nextdns.io/3c934b";
    };
  };

  # firecrawl-local looks for a Chrome/Chromium in FHS paths (/usr/bin/chromium
  # etc.) and PATH, neither of which reliably finds NixOS' wrapper. Point it at
  # the system Chromium explicitly.
  environment.sessionVariables.FIRECRAWL_CHROME_PATH = "${pkgs.chromium}/bin/chromium";
}
