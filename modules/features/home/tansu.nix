{
  # tansu reads its colors from the terminal palette by default, so stylix's base16
  # scheme applies without a [theme] section.
  flake.homeModules.tansu =
    { inputs, ... }:
    {
      imports = [ inputs.tansu.homeManagerModules.default ];
      programs.tansu.enable = true;
    };
}
