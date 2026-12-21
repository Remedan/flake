{...}:
{
  home = {
    username = "rem";
    homeDirectory = "/home/rem";
  };
  userModules = {
    dev = {
      python.enable = true;
      rust.enable = true;
      jetbrains.enable = true;
    };
    claude.desktop.enable = true;
  };
}
