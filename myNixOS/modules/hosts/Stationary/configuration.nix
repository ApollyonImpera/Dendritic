{ self, inputs, ... }: {

  flake.nixosModules.StationaryConfiguration = { pkgs, lib, ... }: {
    imports = [
      self.nixosModules.StationaryHardware
      self.nixosModules.plasma
      self.nixosModules.gaming
    ];

  boot = {
	loader = {
		systemd-boot.enable = true;
		efi.canTouchEfiVariables = true;
	};
	kernelPackages = pkgs.linuxPackages_latest;
	kernelParams = [ "preempt=full" "threadirqs" ];
	kernel.sysctl."vm.max_map_count" = 2147483642;
  };

  nix.settings.experimental-features = [ "nix-command" "flakes" ];
  nixpkgs.config.allowUnfree = true;   # needed for NVIDIA driver + Steam

  networking.hostName = "Stationary";
  networking.networkmanager.enable = true;

  time.timeZone = "Europe/Berlin";
  i18n.defaultLocale = "en_GB.UTF-8";
  i18n.extraLocaleSettings = {
	LC_ADDRESS = "de_DE.UTF-8";
	LC_IDENTIFICATION = "de_DE.UTF-8";
	LC_MEASUREMENT = "de_DE.UTF-8";
	LC_MONETARY = "de_DE.UTF-8";
	LC_NAME = "de_DE.UTF-8";
	LC_NUMERIC = "de_DE.UTF-8";
	LC_PAPER = "de_DE.UTF-8";
	LC_TELEPHONE = "de_DE.UTF-8";
	LC_TIME = "de_DE.UTF-8";
  };

  environment.sessionVariables = {
    XKB_DEFAULT_LAYOUT = "de";
  };

  users.users."apollyon" = let
    # Temporary backport of nixpkgs#596428 (commit 7bdf9f8): Discord 1.0.170+
    # only loads its bundled modules when resources/build_info.json sets
    # disableUpdater + localModulesRoot. The pinned nixpkgs (c555305) does not,
    # so Discord dies with "Cannot find module 'discord_desktop_core'".
    # Remove this once the nixpkgs input contains 7bdf9f8 and use plain `discord`.
    discord-fixed = pkgs.discord.override {
      unwrappedDiscord = pkgs.discord.passthru.unwrappedDiscord.overrideAttrs (old: {
        nativeBuildInputs = (old.nativeBuildInputs or [ ]) ++ [ pkgs.jq ];
        postInstall = (old.postInstall or "") + ''
          for app in $out/opt/*/; do
            jq --arg root "''${app}modules" '. + { disableUpdater: true, localModulesRoot: $root }' \
              "$app/resources/build_info.json" > build_info.json
            install -m444 build_info.json "$app/resources/build_info.json"
          done
        '';
      });
    };
  in {
    isNormalUser = true;
    description = "apollyon";
    extraGroups = [ "networkmanager" "wheel" "gamemode" ];
    packages = with pkgs; [
	firefox
	wine
	bottles
	thunderbird
	discord-fixed
	heroic
	lutris
	keepassxc
	obsidian
	git
	kitty
	btop
      ];
    };

    environment.systemPackages = with pkgs; [
      vim
      neovim
    ];

  security = {
	polkit.enable = true;
	rtkit.enable = true;
  };
  services = {
	dbus.enable = true;
	fstrim.enable = true;          # periodic TRIM for both SSDs
	printing.enable = true;
	fwupd.enable = true;
	scx-loader = {
	  enable = true;
	  schedsPackages = [ pkgs.scx.rustscheds ];
	  config.default_sched = "scx_lavd";
	};
	pipewire = {
	  enable = true;
	  alsa.enable = true;
	  alsa.support32Bit = true;    # 32-bit game audio
	  pulse.enable = true;
	};
  };

  hardware = {
	graphics.enable = true;
	enableRedistributableFirmware = true;  # default, explicit for clarity
  };

  system.stateVersion = "26.05";  # keep same as your laptop; don't change later
 };
}
