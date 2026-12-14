# All flake inputs are declared here so flake-file can regenerate flake.nix.
# Run `nix run .#write-flake` after adding or changing any input.
{ lib, ... }:
{
  flake-file.inputs = {
    # mkForce: flake-file's own import-tree.nix defaults this to
    # "github:denful/import-tree"; keep the already-locked vic pin.
    import-tree.url = lib.mkForce "github:vic/import-tree";
    nixpkgs.url = "github:NixOS/nixpkgs?ref=nixos-unstable";
    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    impermanence.url = "github:nix-community/impermanence";
    nix-cachyos-kernel.url = "github:xddxdd/nix-cachyos-kernel/6ee6809bdeb4bd0d6692c2f5cbb33f4846528edf";
    nix-index-database = {
      url = "github:nix-community/nix-index-database";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    nix-versions = {
      url = "github:vic/nix-versions";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    plasma-manager = {
      url = "github:nix-community/plasma-manager";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.home-manager.follows = "home-manager";
    };
    stylix = {
      url = "github:danth/stylix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    nix-flatpak.url = "github:gmodena/nix-flatpak/?ref=latest";
    spicetify-nix = {
      url = "github:Gerg-L/spicetify-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    vscode-server.url = "github:nix-community/nixos-vscode-server"; # https://github.com/nix-community/nixos-vscode-server
    # niri = {
    #   url = "github:sodiboo/niri-flake";
    #   inputs.nixpkgs.follows = "nixpkgs";
    # };
    niri = {
      url = "github:aullisia/niri-flake";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    noctalia = {
      url = "github:noctalia-dev/noctalia";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    noctalia-greeter.url = "github:noctalia-dev/noctalia-greeter";
    # No `inputs.nixpkgs.follows` on purpose: overriding Luciole's nixpkgs
    # changes its derivation hash and misses the upstream Cachix cache (see
    # https://docs.noctalia.dev/luciole/installation/). The `cachix` branch
    # always points at the latest cached commit.
    luciole.url = "github:noctalia-dev/luciole/cachix";
    blender-bin.url = "github:edolstra/nix-warez?dir=blender";
  };
}