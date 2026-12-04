{ ... }:

{
  system.defaults = {
    dock = {
      autohide = true;
      mru-spaces = false;
      show-recents = false;
      tilesize = 32;
      persistent-apps = [ ];
      persistent-others = [ ];
    };

    finder = {
      FXDefaultSearchScope = "SCcf";
      FXPreferredViewStyle = "clmv";
      FXEnableExtensionChangeWarning = false;
      CreateDesktop = false;
      ShowPathbar = true;
      ShowStatusBar = true;
      AppleShowAllFiles = true;
    };

    NSGlobalDomain = {
      AppleInterfaceStyle = "Dark";
      # Full keyboard navigation (2 on Sonoma and later).
      AppleKeyboardUIMode = 2;
      AppleShowAllExtensions = true;
      AppleShowAllFiles = true;
      InitialKeyRepeat = 15;
      KeyRepeat = 2;
      NSAutomaticCapitalizationEnabled = false;
      NSAutomaticDashSubstitutionEnabled = false;
      NSAutomaticPeriodSubstitutionEnabled = false;
      NSAutomaticQuoteSubstitutionEnabled = false;
      NSAutomaticSpellingCorrectionEnabled = false;
      ApplePressAndHoldEnabled = false;
      "com.apple.keyboard.fnState" = true;
      "com.apple.swipescrolldirection" = false;
    };

    screensaver.askForPasswordDelay = 10;

    CustomUserPreferences = {
      # Cursor blink periods long enough that it effectively doesn't blink.
      NSGlobalDomain = {
        NSTextInsertionPointBlinkPeriod = 10000.0;
        NSTextInsertionPointBlinkPeriodOn = 10000.0;
        NSTextInsertionPointBlinkPeriodOff = 10000.0;
      };
      "com.microsoft.VSCode".ApplePressAndHoldEnabled = false;
    };
  };
}
