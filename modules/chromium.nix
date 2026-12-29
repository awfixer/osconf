{ config, lib, pkgs, ... }:

let
  # 1Password extension ID from Chrome Web Store
  # https://chrome.google.com/webstore/detail/1password---password-mana/aeblfdkhhhdcdjpifhhbdiojplfjncoa
  onePasswordExtId = "aeblfdkhhhdcdjpifhhbdiojplfjncoa";

  # NextDNS Root CA (O=NextDNS Inc., CN=NextDNS Root CA), SHA-256
  # 99:68:AE:DF:68:37:63:A6:60:96:78:4B:8B:A7:F4:DC:EE:F8:67:99:4F:AE:15:4D:47:F6:89:DB:FB:66:17:D8.
  # Source file: ./certs/nextdns-root-ca.cer. Chromium 132+ CACertificates
  # policy expects base64-encoded DER, so this is
  #   openssl x509 -in certs/nextdns-root-ca.cer -outform DER | base64 -w0
  nextDnsRootCaBase64 = "MIIFLjCCAxagAwIBAgIQalXDHRVvw+d6lDC8u80XMTANBgkqhkiG9w0BAQsFADAxMRUwEwYDVQQKEwxOZXh0RE5TIEluYy4xGDAWBgNVBAMTD05leHRETlMgUm9vdCBDQTAeFw0yMDAxMDEwMDAwMDBaFw00MDAxMDEwMDAwMDBaMDExFTATBgNVBAoTDE5leHRETlMgSW5jLjEYMBYGA1UEAxMPTmV4dEROUyBSb290IENBMIICIjANBgkqhkiG9w0BAQEFAAOCAg8AMIICCgKCAgEA/XxolBTLZlK7723ufhb39RHo8e4IiXohvVtTucUxEhHKzxhnexKMOHDbFoBniGOuepFoIbHAP86pERXUQ2GatNftAnCZp+WAIlmoHRgwVM93AhEus54YIrZa5MZJdu1BLWxanRzCzCLy+j3a6Lda3fpMsIrB2DFI1uupfRre4FCXGiEjJ7Sg0pstecH+7RYGr5lFhsl1n7RZQ1qKOk0jY3h6UtGyujodz9PXHtG6AA3GpAlNOAseIHwhzwVhYJlVysG8oLOy2wq4GEnomU/l/9B1SC24815LAV+uyGLcyYdXO3QnK0borz46hGg532HCVXZ8I3azioaVs+z5GiFKa7tPH3s2Y4do846i1Hr8aTXrCCcGKguDqHblRsA+lsp7qZldbBmx65UJjTv3qm4AH2ktAX4Oqz/hH92fqkol+CWgtkxTNbOSv9Ypu+wRkRFCiiK6wBj1fQulkZy2E03RYuGywx53312L0mPRgRpDl6K4nkXZ+IfkJKxVvHTg6kD9yXy8H7zBNfLYVhODydFpSZANj7qE/UQ7sWnRBoX3EEA2Sz9X64LfCNSMe39gxjR2l9tsy84LIwimyEWF5wh+amlpS0NUJqHV4a7DaymBhFL6LdruDXhuoK72rUalVDA0xIrYPA5QA6o9xZpN3shfB2fbQffkybF+WCeUEHdE1skCAwEAAaNCMEAwDgYDVR0PAQH/BAQDAgEGMA8GA1UdEwEB/wQFMAMBAf8wHQYDVR0OBBYEFHX0wb8dexh2ldvQgETQerb8fQCvMA0GCSqGSIb3DQEBCwUAA4ICAQBIbfu2TLg+CssHmc70EA4qYlV1jhsJeIgzqlq0TfhIlupUsAD/KQHnm1bHqexMQaABCAdy1u59MVeYIxXQI4bIaQqZXTnvgPdB/9FAzMIO0DZEzXLPVsoWq/jnSUHdv3RKttJke002CmfyjXS+mVjVYAwgCs/Plidwf5jGH6tYc3L/UvNIoq4DSoCe0/w81209TB5ijWfxiL7JbX+J0HnvxPRK1Esv8hzwaPxbaAFSOlDnWAazMl+28AhfA1qkZybQIvJg/VjYzLCBoDLwb1TpYehO8dFU3cKWjwqKmSN6siKdHLQWpzoembyFwaJF5frcWeNUd4i82yRykZMErvURYRv66jQSiF7m6SE5Uzxmonxv6srb6Fe0jNSPzjnraFTDGaKl8fBtrSS17++HUbr+PTetQTXrZE5eMoSszZTnnRPBoNLtdOuaw0TPcawbOieeSgK9VuOn/fLqRDpY8c6K2gyz2MUq2G5J93ZWpbjMAd5f4YYHIlCpkpqhCBhK9+o7vk/seHd8F1YrsOLlmCgQ1n5uIddHWkYOhBYN/Y8gr6x1jjBGPQnD81DntVLY1P0f4iAn43RAOPRLJ1/Q1eUlZcbd1vJ6TBcDvDOfOJV6sY6mcu1Uj0gIlzm2Y8Uii4ZPXRpyFidVsWxF2skF71ZPVwXU/+SMTJafHvKY9KU8kA==";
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
      CACertificates = [ nextDnsRootCaBase64 ];
      DnsOverHttpsMode = "secure";
      DnsOverHttpsTemplates = "https://dns.nextdns.io/3c934b";
    };
  };

  # firecrawl-local looks for a Chrome/Chromium in FHS paths (/usr/bin/chromium
  # etc.) and PATH, neither of which reliably finds NixOS' wrapper. Point it at
  # the system Chromium explicitly.
  environment.sessionVariables.FIRECRAWL_CHROME_PATH = "${pkgs.chromium}/bin/chromium";
}
