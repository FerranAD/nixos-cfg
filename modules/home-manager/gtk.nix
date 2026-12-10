{
  pkgs,
  config,
  inputs,
  ...
}:
{
  home.sessionVariables.GTK_THEME = "rose-pine";

  gtk = {
    enable = true;
    gtk4.theme = config.gtk.theme;
    theme = {
      name = "rose-pine";
      package =
        inputs.nixpkgs-desktop-legacy.legacyPackages.${pkgs.stdenv.hostPlatform.system}.rose-pine-gtk-theme;
    };
  };
}
