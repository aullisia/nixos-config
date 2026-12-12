{ den, inputs, ... }:
{
  den.aspects.aul = {
    includes = with den.aspects; [
      # -- Desktop --
      # plasma

      niri
      noctalia-greeter #greetd

      # -- System stuff --
      themes
      stylix
      zsh
      lsd
      git
      bat
      fastfetch
      bluetooth
      flatpak
      nh
      tailscale

      # -- Dev --
      godot
      direnv
      helix
      jetbrains
      vscode
      virt-manager

      # -- Apps --
      librewolf
      ghostty
      vesktop
      spicetify
      gpuscreenrecorder
      syncthing
      mullvad-vpn
      yazi

      # -- Gaming --
      steam
      heroic
      mangohud
      prismlauncher
    ];

    homeManager =
    {
      pkgs,
      lib,
      ...
    }:
    {
      # User packages
      home.packages = with pkgs; [
        # Development
        blender
        tree
        inputs.nix-versions.packages.${pkgs.stdenv.hostPlatform.system}.default
        filezilla
        blockbench

        # Image / Media
        qimgv
        vlc
        pinta
        audacity
        lmms
        unzip
        p7zip
        ani-cli

        # Office / Productivity
        hunspell
        hunspellDicts.nl_NL
        libreoffice-qt
        obsidian
        brave
        thunderbird
        geogebra6

        # Gaming
        deadlock-mod-manager
        spencer-macro-utilities
        ahwoo
        moonlight-qt

        # Other
        efibootmgr
        qdirstat
        impression # USB media writer
        mission-center
        qbittorrent
        rimsort
        geteduroam
        element-desktop
        commet-chat
      ];

      services.flatpak.packages = [
        "org.vinegarhq.Sober"
        "org.vinegarhq.Vinegar"
        "org.ferdium.Ferdium"
        "app.twintaillauncher.ttl"
        "com.github.tchx84.Flatseal"
        "app.fluxer.Fluxer"
      ];
    };

    nixos =
      { ... }:
      {
        # Passwords are declarative, not interactive `passwd` — this is the
        # One-time setup per hash file (from a root shell, chrooted or not):
        #   mkdir -p /persistent/etc/users
        #   mkpasswd -m sha-512 > /persistent/etc/users/aul.hash
        #   chmod 600 /persistent/etc/users/aul.hash
        # (same for root.hash). `mkpasswd` is in the `mkpasswd` package —
        # `nix run nixpkgs#mkpasswd -- -m sha-512` works from the install ISO.
        users.mutableUsers = false;

        users.users.aul = {
          description = "aul";
          hashedPasswordFile = "/persistent/etc/users/aul.hash";
          extraGroups = [
            "networkmanager"
            "audio"
            "video"
            "input"
            "libvirtd"
            "dialout"
          ];
        };

        users.users.root.hashedPasswordFile = "/persistent/etc/users/root.hash";
      };
  };
}