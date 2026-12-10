{ pkgs, lib, pyprlandPkg, package }:
let
  pactl = "${pkgs.pulseaudio}/bin/pactl";
  playerctl = "${pkgs.playerctl}/bin/playerctl";
  brightnessctl = "${pkgs.brightnessctl}/bin/brightnessctl";
  hyprctl = "${pkgs.hyprland}/bin/hyprctl";
  fuzzel = "${pkgs.fuzzel}/bin/fuzzel";
  jq = "${pkgs.jq}/bin/jq";
  takeScreenshot = "${pkgs.grimblast}/bin/grimblast save area - | ${pkgs.ksnip}/bin/ksnip -";
  getKeyboardLayout = pkgs.pkgs.writeShellScriptBin "getKeyboardLayout" ''
    ${hyprctl} devices -j |
    ${jq} -r '.keyboards[] | .active_keymap' | head -n1
  '';
  keyboardChange = pkgs.pkgs.writeShellScriptBin "keyboardChange" ''
      ${hyprctl} \
    --batch "$(
      ${hyprctl} devices -j |
        ${jq} -r '.keyboards[] | .name' |
        while IFS= read -r keyboard; do
          printf '%s %s %s;' 'switchxkblayout' "$keyboard" 'next'
        done
    )"
    ${pkgs.libnotify}/bin/notify-send --icon=${./icons/keyboard-layout.svg} "Layout changed to" "$(${lib.getExe getKeyboardLayout})" --expire-time=1500
  '';
  clearClipboard = "sleep 15 && ${pkgs.clipse}/bin/clipse -clear";
in
''
  local function exec(key, command)
    hl.bind(key, hl.dsp.exec_cmd(command))
  end

  hl.bind("SUPER + W", hl.dsp.window.close())
  hl.bind("SUPER + H", hl.dsp.focus({ direction = "left" }))
  hl.bind("SUPER + L", hl.dsp.focus({ direction = "right" }))
  hl.bind("SUPER + K", hl.dsp.focus({ direction = "up" }))
  hl.bind("SUPER + J", hl.dsp.focus({ direction = "down" }))
  hl.bind("SUPER + F", hl.dsp.window.float({ action = "toggle" }))
  hl.bind("SUPER + SHIFT + TAB", hl.dsp.window.fullscreen({ mode = "fullscreen", action = "toggle" }))
  hl.bind("SUPER + TAB", hl.dsp.window.fullscreen({ mode = "maximized", action = "toggle" }))
  hl.bind("SUPER + mouse:272", hl.dsp.window.drag(), { mouse = true })
  hl.bind("SUPER + mouse:273", hl.dsp.window.resize(), { mouse = true })

  if hl.plugin.hymission then
    hl.bind("SUPER + O", function() hl.plugin.hymission.toggle("onlycurrentworkspace") end)
    hl.bind("Super_L", function() hl.plugin.hymission.toggle("forceall") end, { release = true })
  end

  exec("SUPER + N", "${pkgs.firefox}/bin/firefox")
  exec("SUPER + M", "${fuzzel} --show run")
  exec("SUPER + P", "${pkgs.nwg-displays}/bin/nwg-displays")
  exec("SUPER + E", "${pkgs.rofimoji}/bin/rofimoji --selector fuzzel --action copy")
  exec("SUPER + Y", "passMenu && ${clearClipboard}")
  exec("SUPER + SHIFT + L", "loginctl lock-session")
  exec("SUPER + V", "${pkgs.kitty}/bin/kitty --class clipse ${pkgs.clipse}/bin/clipse")
  exec("SUPER + Return", "${pkgs.kitty}/bin/kitty")
  exec("SUPER + I", "${keyboardChange}/bin/keyboardChange")
  exec("SUPER + Space", "${pyprlandPkg}/bin/pypr toggle term")
  exec("SUPER + U", "${package}/bin/hyprpanel t powermenu")
  exec("XF86MonBrightnessDown", "${brightnessctl} set 5%-")
  exec("XF86MonBrightnessUp", "${brightnessctl} set +5%")
  exec("Print", "${takeScreenshot}")

  exec("XF86AudioRaiseVolume", "${pactl} set-sink-volume @DEFAULT_SINK@ +5%")
  exec("XF86AudioLowerVolume", "${pactl} set-sink-volume @DEFAULT_SINK@ -5%")
  exec("XF86AudioMute", "${pactl} set-sink-mute @DEFAULT_SINK@ toggle")
  exec("XF86AudioMicMute", "${pactl} set-source-mute @DEFAULT_SOURCE@ toggle")
  exec("XF86AudioPlay", "${playerctl} play-pause")
  exec("XF86AudioNext", "${playerctl} next")
  exec("XF86AudioPrev", "${playerctl} previous")

  for workspace = 1, 9 do
    local key = workspace <= 4 and tostring(workspace) or "F" .. (workspace - 4)
    hl.bind("SUPER + " .. key, hl.dsp.focus({ workspace = workspace }))
    hl.bind("SUPER + SHIFT + " .. key, hl.dsp.window.move({ workspace = workspace }))
  end
''
