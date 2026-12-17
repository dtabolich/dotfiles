{ user, ... }:

{
  # Determinate already manages the Nix daemon, so nix-darwin shouldn't.
  nix.enable = false;

  nixpkgs.config.allowUnfree = true;
  nixpkgs.hostPlatform = "aarch64-darwin"; # use x86_64-darwin for Intel CPU

  system.primaryUser = user;
  users.users.${user} = {
    home = "/Users/${user}";
  };
  system.stateVersion = 6;

  # /etc/pam.d is SIP-protected on this macOS; managing sudo_local fails activation.
  security.pam.services.sudo_local.enable = false;

  system.defaults = {
    NSGlobalDomain = {
      AppleInterfaceStyle = "Dark";
      KeyRepeat = 2;          # fast key repeat
      InitialKeyRepeat = 15;  # short delay before repeat
      # Keep the menu bar visible on normal Spaces/displays. WezTerm native
      # fullscreen still hides it on its own Space; true would hide it everywhere.
      _HIHideMenuBar = false;
      AppleShowAllExtensions = true;
    };
    # Dock always visible, so its icons are always clickable. Autohide is the part that
    # kept failing on macOS 27: the Dock's own log showed it revealing seconds late and
    # then hiding with the cursor stationary, so a click aimed at it landed on nothing.
    # An always-visible Dock removes that reveal path entirely. Fullscreen apps still
    # hide the Dock while focused - that is macOS behaviour, not this setting.
    dock.autohide = false;
    finder.FXPreferredViewStyle = "Nlsv";  # list view by default
    finder.CreateDesktop = false;          # clean desktop
    trackpad.Clicking = true;              # tap to click
  };
  nix-homebrew = {
    enable = true;
    inherit user;
    # Adopt the existing /opt/homebrew install; keeps bottles, replaces Homebrew itself.
    autoMigrate = true;
  };
  homebrew = {
    enable = true;
    onActivation.cleanup = "zap";  # remove anything not listed here
    # autoUpdate off: Homebrew's cask API currently breaks `powershell` fetch mid-bundle.
    # rebuild.sh runs `brew update` before activation, so upgrade still sees fresh versions.
    onActivation.autoUpdate = false;
    onActivation.upgrade = true;    # brew upgrade for outdated brews/casks on every switch
    onActivation.extraFlags = [ "--force" ];

    # Minimal brew: darwin gaps + agent multiplexer. Everyday CLIs live in home.nix.
    brews = [
      "herdr"
      # Markdown viewer (TUI). Formula is leaf-markdown-viewer, NOT "leaf" -
      # the plain "leaf" formula is an unrelated, deprecated Go reloader and
      # the two conflict. Upgrades come from rebuild, not `leaf --update`.
      "leaf-markdown-viewer"
      "pi-coding-agent"
      "kimi-code"
      # Agent workflow CLIs. Homebrew keeps OpenSpec 2.x; locked nixpkgs still has 1.x.
      "worktrunk"
      "openspec"
      "colima"
      "docker"
      "docker-buildx"
      "docker-compose"
      "docker-credential-helper"
    ];
    casks = [
      "dotnet-sdk"
      "espanso"
      "maccy"
      "multipass"
      "ollama-app"
      "temurin"
      "wezterm@nightly"
    ];
  };
}
