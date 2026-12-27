{
  lib,
  stdenv,
  fetchurl,
  dpkg,
  autoPatchelfHook,
  makeWrapper,
  wrapGAppsHook3,
  alsa-lib,
  at-spi2-atk,
  at-spi2-core,
  atk,
  cairo,
  cups,
  dbus,
  expat,
  fontconfig,
  freetype,
  gdk-pixbuf,
  glib,
  gsettings-desktop-schemas,
  gtk3,
  libdrm,
  libgbm,
  libglvnd,
  libnotify,
  libpulseaudio,
  libsecret,
  libx11,
  libxcb,
  libxcomposite,
  libxdamage,
  libxext,
  libxfixes,
  libxi,
  libxinerama,
  libxkbcommon,
  libxrandr,
  libxrender,
  libXScrnSaver,
  libxshmfence,
  libXtst,
  libxxf86vm,
  nspr,
  nss,
  pango,
  pciutils,
  pipewire,
  systemd,
  util-linux,
  vulkan-loader,
  wayland,
  xdg-utils,
}:

let
  pname = "command-code-desktop";
  # Maintained by ./update.py from CommandCodeAI/desktop releases.
  source = lib.importJSON ./sources.json;

  runtimeDeps = [
    alsa-lib
    at-spi2-atk
    at-spi2-core
    atk
    cairo
    cups
    dbus
    expat
    fontconfig
    freetype
    gdk-pixbuf
    glib
    gtk3
    libdrm
    libgbm
    libglvnd
    libnotify
    libpulseaudio
    libsecret
    libx11
    libxcb
    libxcomposite
    libxdamage
    libxext
    libxfixes
    libxi
    libxinerama
    libxkbcommon
    libxrandr
    libxrender
    libXScrnSaver
    libxshmfence
    libXtst
    libxxf86vm
    nspr
    nss
    pango
    pipewire
    stdenv.cc.cc
    systemd
    util-linux
    vulkan-loader
    wayland
  ];

  rpath = lib.makeLibraryPath runtimeDeps;
  appRoot = "$out/lib/command-code-desktop";
in
stdenv.mkDerivation {
  inherit pname;
  inherit (source) version;

  src = fetchurl {
    inherit (source) url hash;
  };

  nativeBuildInputs = [
    dpkg
    autoPatchelfHook
    makeWrapper
    wrapGAppsHook3
  ];

  buildInputs = runtimeDeps ++ [
    # wrapGAppsHook3 reads the settings schemas from buildInputs.
    gsettings-desktop-schemas
  ];

  # Wrap only the launcher. The Nix store cannot setuid chrome-sandbox.
  dontWrapGApps = true;
  dontConfigure = true;
  dontBuild = true;
  dontStrip = true;

  unpackPhase = ''
    runHook preUnpack
    dpkg-deb -x $src .
    runHook postUnpack
  '';

  installPhase = ''
    runHook preInstall

    mkdir -p ${appRoot} $out/bin $out/share
    cp -a "opt/Command Code/." ${appRoot}/
    chmod -R u+w ${appRoot}
    rm -f ${appRoot}/chrome-sandbox

    if [ -e ${appRoot}/libvulkan.so.1 ]; then
      rm -f ${appRoot}/libvulkan.so.1
      ln -s ${lib.getLib vulkan-loader}/lib/libvulkan.so.1 ${appRoot}/libvulkan.so.1
    fi

    cp -a usr/share/. $out/share/
    substituteInPlace $out/share/applications/command-code.desktop \
      --replace-fail 'Exec="/opt/Command Code/command-code" %U' \
      "Exec=$out/bin/command-code-desktop %U"

    install -Dm644 ${appRoot}/LICENSE.electron.txt \
      $out/share/licenses/command-code-desktop/LICENSE.electron.txt

    runHook postInstall
  '';

  # gappsWrapperArgs is filled in preFixupPhases, before this hook.
  preFixup = ''
    makeWrapper ${appRoot}/command-code $out/bin/command-code-desktop \
      "''${gappsWrapperArgs[@]}" \
      --prefix LD_LIBRARY_PATH : "${appRoot}:${rpath}" \
      --prefix PATH : ${
        lib.makeBinPath [
          pciutils
          xdg-utils
        ]
      } \
      --set CMD_DISABLE_AUTO_UPDATE 1 \
      --add-flags "--no-sandbox" \
      --add-flags "--ozone-platform-hint=auto" \
      --add-flags "--enable-features=WaylandWindowDecorations" \
      --add-flags "--enable-wayland-ime=true"
  '';

  meta = {
    description = "Command Code desktop app";
    homepage = "https://commandcode.ai/";
    changelog = "https://github.com/CommandCodeAI/desktop/releases/tag/v${source.version}";
    downloadPage = "https://commandcode.ai/download/linux?arch=x64";
    license = lib.licenses.asl20;
    platforms = [ "x86_64-linux" ];
    mainProgram = "command-code-desktop";
    sourceProvenance = with lib.sourceTypes; [ binaryNativeCode ];
  };
}
