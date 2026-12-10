{
  lib,
  hyprland,
  hyprlandPlugins,
  cmake,
  python3,
  glib,
  gtk4,
  libadwaita,
  gtk4-layer-shell,
  wayland,
  libsysprof-capture,
  pcre2,
  src,
}:

# Pinned for Hyprland 0.57.2; update the source alongside the compositor.
hyprlandPlugins.mkHyprlandPlugin {
  pluginName = "hymission";
  version = "0.13.0";
  inherit src;

  nativeBuildInputs = [
    cmake
    python3
  ];
  buildInputs = [
    glib
    gtk4
    libadwaita
    gtk4-layer-shell
    wayland
    libsysprof-capture
    pcre2
  ];

  cmakeFlags = [
    # The plugin discovers its search helper beside libhymission.so.
    (lib.cmakeFeature "CMAKE_INSTALL_LIBEXECDIR" "lib")
    (lib.cmakeFeature "HYPRLAND_TEST_EXECUTABLE" "${hyprland}/bin/.Hyprland-wrapped")
  ];

  doCheck = true;
  checkPhase = ''
    runHook preCheck
    ctest --output-on-failure
    runHook postCheck
  '';

  meta = {
    description = "Mission Control-style overview for Hyprland";
    homepage = "https://github.com/gfhdhytghd/hymission";
    license = lib.licenses.gpl3Only;
  };
}
