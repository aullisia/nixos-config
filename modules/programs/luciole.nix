{ den, inputs, ... }:

{
  # Luciole (github:noctalia-dev/luciole) as the default file manager,
  # replacing Nemo. modules/programs/nemo.nix is deliberately kept intact so
  # Nemo can be restored by re-including `den.aspects.nemo` in the niri
  # aspect instead of this one.
  den.aspects.luciole = {
    nixos = { pkgs, ... }:
    {
      # Trash and remote folders (sftp/smb/WebDAV) need GVfs services; the
      # Luciole package/module does not enable them itself (upstream docs).
      services.gvfs.enable = true;
      services.udisks2.enable = true;

      security.polkit.enable = true;
      security.polkit.extraConfig =
        ''
          polkit.addRule(function(action, subject) {
            if (subject.user == "aul" &&
                (action.id == "org.freedesktop.udisks2.filesystem-mount" ||
                 action.id == "org.freedesktop.udisks2.filesystem-mount-system" ||
                 action.id == "org.freedesktop.udisks2.filesystem-mount-other-seat" ||
                 action.id == "org.freedesktop.udisks2.filesystem-unmount-others" ||
                 action.id == "org.freedesktop.udisks2.filesystem-unmount-other-seat")) {
              return polkit.Result.YES;
            }
          });
        '';

      services.udev.extraRules = ''
        # Ignore all NVMe partitions by default so only the ones we want are shown
        KERNEL=="nvme[0-9]*", ENV{UDISKS_IGNORE}="1"
        # Unignore only the shared drive by UUID (stable across drive reordering)
        ENV{ID_FS_UUID}=="8A42029B42028BDF", ENV{UDISKS_IGNORE}="0"
      '';
    };

    homeManager = { pkgs, ... }:
    {
      imports = [ inputs.luciole.homeModules.default ];

      programs.luciole = {
        enable = true;
        settings.browser = {
          # Match the old Nemo preferences (show-hidden-files, ghostty terminal).
          show_hidden = true;
          terminal_command = "ghostty";
          # "auto" follows the [colors] table Noctalia's Luciole template
          # writes to ~/.config/luciole/colors.toml (see the niri aspect's
          # theme.templates), so Luciole tracks the Noctalia palette and
          # light/dark mode. That file is runtime-owned by Noctalia — do not
          # declare it here, the two would fight over the same path.
          color_scheme = "auto";
        };
      };

      xdg.mimeApps = {
        enable = true;
        defaultApplications = {
          "inode/directory" = [ "dev.noctalia.luciole.desktop" ];
        };
      };
    };
  };
}
