{ config, niriHost, ... }:
let
  workspacesByHost = {
    b660 = {
      "chat" = {
        open-on-output = "LG Electronics MP59G 0x01010101";
      };

      "music" = {
        open-on-output = "LG Electronics MP59G 0x01010101";
      };
    };

    auronix = {
      "1-laptop-empty" = {
        open-on-output = "BOE NE160QDM-NYM Unknown";
      };

      "chat" = {
        open-on-output = "BOE NE160QDM-NYM Unknown";
      };

      "music" = {
        open-on-output = "BOE NE160QDM-NYM Unknown";
      };
    };
  };

    outputsByHost = {
    b660 = {
      "Samsung Electric Company LC34G55T HNTX201841" = {
        mode = {
          width = 3440;
          height = 1440;
          refresh = 164.999;
        };

        scale = 1.2;
        position = {
          x = 0;
          y = 0;
        };
      };

      "LG Electronics MP59G 0x01010101" = {
        mode = {
          width = 1920;
          height = 1080;
          refresh = 74.973;
        };
      };
    };

    auronix = {
      "PNP(AOC) 25G3ZM WKRRCHA001344" = {
        mode = {
          width = 1920;
          height = 1080;
          refresh = 144.067;
        };

        scale = 1.0;

        position = {
          x = 0;
          y = 0;
        };
      };

      # Laptop display on the right
      "BOE NE160QDM-NYM Unknown" = {
        mode = {
          width = 2560;
          height = 1600;
          refresh = 165.000;
        };

        scale = 1.5;

        position = {
          # AOC logical width: 1920
          x = 1920;
          y = 0;
        };
      };
    };
  };

  workspaces =
    workspacesByHost.${niriHost.name}
      or (throw "No Niri workspace configuration for host: ${niriHost.name}");

  outputs =
    outputsByHost.${niriHost.name}
      or (throw "No Niri output configuration for host: ${niriHost.name}");
in
{
  programs.niri.settings = {
    prefer-no-csd = true;

    inherit workspaces outputs;

    hotkey-overlay = {
      skip-at-startup = true;
    };

    layout = {
      # Transparent so the Noctalia wallpaper (placed on the backdrop) shows
      # through at all times.
      background-color = "#00000000";

      focus-ring = {
        enable = true;
        width = 3;
        active = {
          color = "#b4befe";
        };
        inactive = {
          color = "#acb0be";
        };
      };

      preset-column-widths = [
        { proportion = 0.33333; }
        { proportion = 0.5; }
        { proportion = 0.66667; }
      ];

      gaps = 16;

      center-focused-column = "never";
      default-column-width = { proportion = 0.5; };
    };

    input = {
      keyboard = {
        xkb = {
          layout = "us";
        };

        numlock = true;
      };

      touchpad = {
        click-method = "button-areas";
        dwt = true;
        dwtp = true;
        natural-scroll = true;
        scroll-method = "two-finger";
        tap = true;
        tap-button-map = "left-right-middle";
        middle-emulation = true;
        accel-profile = "adaptive";
      };

      mouse = {
        accel-speed = 0.2;
        accel-profile = "flat";
      };

      focus-follows-mouse.enable = false;
      warp-mouse-to-focus.enable = false;
    };

    cursor = {
      size = config.stylix.cursor.size;
      theme = config.stylix.cursor.name;
    };

    environment = {
      CLUTTER_BACKEND = "wayland";
      GDK_BACKEND = "wayland,x11";
      MOZ_ENABLE_WAYLAND = "1";
      NIXOS_OZONE_WL = "1";
      QT_QPA_PLATFORM = "wayland";
      QT_WAYLAND_DISABLE_WINDOWDECORATION = "1";
      ELECTRON_OZONE_PLATFORM_HINT = "auto";

      XDG_SESSION_TYPE = "wayland";
      XDG_CURRENT_DESKTOP = "niri";
      DISPLAY = ":0";
    };

    blur = {
      enable = true;
      # Niri's blur noise is per-pixel dither against banding. At 0.05 it
      # renders as coarse visible grain on the 1080p AOC (90 dpi) — much
      # less noticeable on the 191 dpi laptop panel. 0.01 keeps a little
      # anti-banding dither without the pixelated look (live-tested).
      noise = 0.01;
      saturation = 1.15;
    };
  };
}
