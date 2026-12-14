{ den, inputs, ... }:
{
  den.aspects.niri = {
    includes = [
      # Luciole replaces Nemo as the file manager. The Nemo aspect
      # (modules/programs/nemo.nix) is kept intact for rollback — swap this
      # line back to `den.aspects.nemo` to restore it.
      den.aspects.luciole
    ];
    nixos =
      { pkgs, lib, ... }:
      {
        imports = [
          # inputs.skwd-wall.nixosModules.default
        ];

        programs.niri = {
          enable = true;
          package = pkgs.niri;
        };

        # Noctalia recommended service (battery widget etc.)
        services.upower.enable = true;

        # Wayland desktop portals — screen sharing/casting in niri and GTK
        # apps. Screen cast/screenshot route through the portal to niri.
        xdg.portal = {
          enable = true;
          extraPortals = [
            pkgs.xdg-desktop-portal-gtk
            pkgs.xdg-desktop-portal-gnome
            # Luciole as the FileChooser (Open/Save dialog) backend.
            inputs.luciole.packages.${pkgs.stdenv.hostPlatform.system}.default
          ];
          # Written into the desktop-specific niri-portals.conf (the session
          # is XDG_CURRENT_DESKTOP=niri, so config.common would be shadowed
          # by it). Other interfaces keep the existing gnome/gtk defaults.
          config.niri = {
            "org.freedesktop.impl.portal.FileChooser" = [ "luciole" "gtk" ];
          };
        };

        # Secret storage for browser/app logins (unlocked via PAM at greetd).
        services.gnome.gnome-keyring.enable = true;
      };

    homeManager =
      { config, pkgs, lib, host, ... }:
      let
        theme = config.modules.theme or { };
        noct = theme.noctalia or { };
        wall = theme.wallpaper or "${inputs.self}/assets/wallpaper/catppuccin_nix_1920x1080.png";
      in
      {
        imports = [
          inputs.niri.homeModules.niri
          ./_parts/settings.nix
          ./_parts/keybinds.nix
          ./_parts/rules.nix
          ./_parts/autostart.nix
          inputs.noctalia.homeModules.default
        ];

        _module.args.niriHost = host;

        programs.niri = {
          enable = true;
          package = pkgs.niri;
        };

        programs.noctalia = {
          enable = true;
          package = pkgs.noctalia;

          # Theme-defined custom palettes (e.g. the AMOLED one) are written to
          # ~/.config/noctalia/palettes/<name>.json and selected via
          # theme.source = "custom" + custom_palette below.
          customPalettes = noct.customPalettes or { };

          settings = {
            theme = {
              mode = noct.mode or "dark";
              source = noct.source or "builtin";
              builtin = noct.builtin or "Catppuccin";
              pure_black_dark = noct.pureBlackDark or false;

              # Built-in Luciole template: Noctalia renders the current
              # palette (incl. derived container colors + dark/light
              # variants) to ~/.config/luciole/colors.toml, which Luciole's
              # "auto" color scheme follows — palette/mode changes in
              # Noctalia propagate to Luciole live.
              templates = {
                enable_builtin_templates = true;
                builtin_ids = [ "luciole" ];
              };
            }
            // lib.optionalAttrs (noct ? customPalette) { custom_palette = noct.customPalette; };

            wallpaper = {
              enabled = true;
              default.path = wall;
            };

            shell.niri_overview_type_to_launch_enabled = true;
            shell.setup_wizard_enabled = false;

            # Noctalia < 5.6 defaulted font_family to "sans-serif" (which
            # fontconfig resolves to DejaVu Sans on this system). 5.6 changed
            # the empty default to follow the GTK/GNOME system font, which
            # Stylix sets to Roboto — pin the old default explicitly.
            shell.font_family = "sans-serif";

            shell.panel = {
              clipboard_placement = "attached";
              clipboard_position = "auto";
              control_center_position = "top_left";
              open_near_click_clipboard = true;
              open_near_click_session = true;
              transparency_mode = "glass";
            };

            shell.screenshot = {
              save_to_file = false;
              directory = "~/Pictures/Screenshots";
              filename_pattern = "screenshot-%Y%m%d_%H%M%S";
              copy_to_clipboard = false;

              freeze_screen = true;
              confirm_region = false;
              remember_last_region = false;
              show_cursor = false;

              pipe_to_command = true;

              pipe_command = ''
                base="$HOME/Pictures/Screenshots"
                dir="$base/$(date +%Y-%m)"
                mkdir -p "$dir"

                file="$dir/screenshot-$(date +%Y%m%d_%H%M%S).png"

                trap 'noctalia msg bar-show' EXIT
                noctalia msg bar-hide

                (
                  for _ in $(seq 1 100); do
                    id=$(niri msg --json windows \
                      | jq -r '.[] | select(.app_id == "com.gabm.satty") | .id' \
                      | head -n1)
                    if [ -n "$id" ]; then
                      niri msg action focus-window --id "$id"
                      break
                    fi
                    sleep 0.02
                  done
                ) &

                satty \
                  --filename - \
                  --output-filename "$file" \
                  --early-exit

                if [ -f "$file" ]; then
                  wl-copy < "$file"
                fi
              '';
            };

            shell.session = {
              actions = [
                { action = "lock"; }
                { action = "logout"; }
                { action = "lock_and_suspend"; }
                { action = "reboot"; }
                { action = "shutdown"; }
                {
                  action = "command";
                  label = "Boot Windows";
                  glyph = "brand-windows";
                  command = "${pkgs.bash}/bin/bash -c 'sudo ${pkgs.efibootmgr}/bin/efibootmgr --bootnext 0000 && systemctl reboot'";
                }
              ];
            };

            plugins = {
              enabled = [
                "noctalia/mpvpaper"
                "icefish/phone-operate"
                "kenn/keybind-cheatsheet"
                "noctalia/timer"
                "noctalia/screen_recorder"
              ];
            };

            bar.default = {
              position = "top";
              background_opacity = 0.44;
              border = "on_surface_variant";
              border_width = 0.5;
              margin_edge = 12;
              margin_ends = 12; 
              radius = 18;
              padding = 5;
              widget_spacing = 4; 

              start = [ "control-center" "clock" ];
              center = [ "workspaces" "group:temps" ];
              end = [ "group:right_icons" ];

              capsule_group = [
                {
                  id = "temps";
                  # "surface_variant" was renamed to "surface_container" in
                  # Noctalia 5.4; the old name logs a config warning.
                  fill = "surface_container";
                  opacity = 0.5;
                  padding = 6.0;
                  members = [ "cpu" "temp" ];
                }
                {
                  id = "right_icons";
                  fill = "surface_container";
                  opacity = 0.5;
                  padding = 6.0;
                  members = [ "tray" "clipboard" "network" "battery" "noctalia/timer:bar" "session" ];
                }
              ];
            };

            widget.network = {
              show_label = false;
            };

            widget.control-center = {
              capsule = true;
              capsule_opacity = 0.5;
              glyph = "snowflake";
            };

            widget.clock = {
              capsule = true;
              capsule_opacity = 0.5;
              format = "{:%H:%M} {:%a %d %b}"; 
              font_family = "sans-serif Bold"; 
            };

            widget.workspaces = {
              capsule = true;
              capsule_opacity = 0.5;
              show_labels = false;
              
              # Renamed from the dead `active_color` key (warned as unknown).
              focused_color = "primary";
              occupied_color = "secondary";
              empty_color = "tertiary";
            };

            widget.tray = { drawer = true; };
            # No `display` key: sysmon presentation is `visualization` +
            # `show_value` now; "none" + show_value is the old text display.
            widget.cpu = { stat = "cpu_temp"; visualization = "none"; show_value = true; };
            widget.temp = { stat = "gpu_temp"; visualization = "none"; show_value = true; };
          };
        };

        home.file."Pictures/Wallpapers/${builtins.baseNameOf wall}".source = wall;

        home.packages = with pkgs; [
          gcr_4
          kdePackages.polkit-kde-agent-1
          xwayland-satellite
          wl-clipboard
          satty

          # noctalia/mpvpaper
          mpv
          mpvpaper

          # icefish/phone-operate
          scrcpy
          android-tools
          kdePackages.kdeconnect-kde
          sshfs
        ];

        xdg.mimeApps = {
          enable = true;

          defaultApplications = {
            "text/html" = [ "librewolf.desktop" ];
            "x-scheme-handler/http" = [ "librewolf.desktop" ];
            "x-scheme-handler/https" = [ "librewolf.desktop" ];
            "application/xhtml+xml" = [ "librewolf.desktop" ];

            "image/png" = [ "qimgv.desktop" ];
            "image/jpeg" = [ "qimgv.desktop" ];
            "image/gif" = [ "qimgv.desktop" ];
            "image/webp" = [ "qimgv.desktop" ];
            "image/bmp" = [ "qimgv.desktop" ];
            "image/tiff" = [ "qimgv.desktop" ];
          };
        };

        services.swayidle = {
          enable = true;
          timeouts = [
            {
              timeout = 300;
              command = "${pkgs.noctalia}/bin/noctalia msg session lock";
            }
          ];
        };

        programs.swaylock.enable = true;
      };
  };
}
