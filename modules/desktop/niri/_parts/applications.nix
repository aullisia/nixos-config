{ pkgs, luciole }:

{
  browser = "${pkgs.librewolf}/bin/librewolf";
  terminal = "${pkgs.ghostty}/bin/ghostty";
  fileManager = "${luciole}/bin/luciole";
  # appLauncher = "${pkgs.walker}/bin/walker";
}
