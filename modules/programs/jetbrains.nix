{ den, inputs, ... }:
{
  den.aspects.jetbrains.homeManager =
    { pkgs, config, ... }:
    {
      home.packages = with pkgs; [
        jetbrains-toolbox
        clion
        intellij-idea
        rider
        webstorm
      ];
    };
}