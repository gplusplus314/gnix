{ ... }:

{
  programs.plasma.configFile.kwinrc."Script-krohnkite" = {
    # Brackets match by substring: the client and Proton's steam_app_<id>.
    ignoreClass = "[steam]";
    # Floats native games, which gnix-effects marks as skipPager.
    floatSkipPagerWindows = true;
  };

  programs.plasma.window-rules = [
    {
      description = "steam and proton games on desktop 9";
      match.window-class = {
        value = "steam";
        type = "substring";
        match-whole = false;
      };
      apply.desktops = {
        value = "Desktop_9";
        apply = "initially";
      };
    }
    {
      description = "steam main window maximized";
      match = {
        window-class = {
          value = "steam";
          type = "exact";
          match-whole = false;
        };
        title = {
          value = "Steam";
          type = "exact";
        };
      };
      apply = {
        maximizehoriz = {
          value = true;
          apply = "initially";
        };
        maximizevert = {
          value = true;
          apply = "initially";
        };
      };
    }
  ];
}
