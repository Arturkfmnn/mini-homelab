# Edit this configuration file to define what should be installed on
# your system. Help is available in the configuration.nix(5) man page, on
# https://search.nixos.org/options and in the NixOS manual (`nixos-help`).

{ config, lib, pkgs, ... }:

{
  sops = {
    defaultSopsFile = ../../secrets/munin.yaml;
    age.keyFile = "/var/lib/sops-nix/munin-key.txt";
    secrets.hashedPassword.neededForUsers = true;
    secrets.minecraftRconPassword = {
      owner = "minecraft";
      group = "minecraft";
      mode = "0400";
    };
    templates."minecraft-rcon.env" = {
      content = ''
        RCON_PASSWORD=${config.sops.placeholder.minecraftRconPassword}
      '';
      owner = "minecraft";
      group = "minecraft";
      mode = "0400";
      restartUnits = [ "minecraft-server-kaufmann.service" ];
    };
  };

  imports =
    [ # Include the results of the hardware scan.
      ./hardware-configuration.nix
    ];

  nix = {
    package = pkgs.nixVersions.stable;
    extraOptions = ''
      experimental-features = nix-command flakes
    '';
  };

  nixpkgs.config.allowUnfree = true;

  # Use the systemd-boot EFI boot loader.
  boot.loader.systemd-boot.enable = true;
  boot.loader.systemd-boot.configurationLimit = 5;
  boot.loader.efi.canTouchEfiVariables = true;
  hardware.cpu.intel.updateMicrocode = true;
  boot.kernelPackages = pkgs.linuxPackages_latest;

  # Server configuration
  zramSwap.enable = true;

  networking.hostName = "munin"; # Define your hostname.
  # Pick only one of the below networking options.
  # networking.wireless.enable = true;  # Enables wireless support via wpa_supplicant.
  networking.networkmanager.enable = true;  # Easiest to use and most distros use this by default.

  # Set your time zone.
  time.timeZone = "Europe/Berlin";

  # Configure network proxy if necessary
  # networking.proxy.default = "http://user:password@proxy:port/";
  # networking.proxy.noProxy = "127.0.0.1,localhost,internal.domain";

  # Select internationalisation properties.
  i18n.defaultLocale = "en_US.UTF-8";
  console = {
    font = "Lat2-Terminus16";
    keyMap = "de";
  #   useXkbConfig = true; # use xkb.options in tty.
  };

  # Enable the X11 windowing system.
  # services.xserver.enable = true;

  # Fixes for longhorn
  systemd.tmpfiles.rules = [
    "L+ /usr/local/bin - - - - /run/current-system/sw/bin/"
  ];
  virtualisation.docker.logDriver = "json-file";

  # Configure keymap in X11
  # services.xserver.xkb.layout = "us";
  # services.xserver.xkb.options = "eurosign:e,caps:escape";

  # Enable touchpad support (enabled default in most desktopManager).
  # services.libinput.enable = true;

  # Define a user account. Don't forget to set a password with ‘passwd’.
  users.users.artur = {
    isNormalUser = true;
    extraGroups = [ "wheel" ]; # Enable ‘sudo’ for the user.
    packages = with pkgs; [
      tree
    ];
    hashedPasswordFile = config.sops.secrets.hashedPassword.path;
    openssh.authorizedKeys.keys = [
      "ssh-rsa AAAAB3NzaC1yc2EAAAADAQABAAACAQDHBPoCDAyJXU/o9QUK52/4bHP+y5STiw6i5KnGJo7LcyubljHPPiyHRb+JwtZ2unCgZZ/DLsluEtqfKqmUEc3uaGISQvpac4i392bS0S89yJDYl2qfZ6/vpTURSGfXkjvYinc4iY0OpkCuiIqv/t5rYL8SigQKUtxZsEWUO3gpLk7b6I611UiElnhPAYL1GZDRHETT8EapoYLxP6h3Wn6xLQ8iS9xK2Mw+DRtuJSZRPrG1sjmLEUt9vCUWigDw/+iLdQ/rlUPEXgdfQ91wnhzaurVkvXsZBBCGEm1mha84zxYqFxbe3Nd1Sghx/gdxWN8KvOUe1EYMBCO1CRg20AaYBj9DNhLLGSYmV91u7ypqv7LbdzJnE2LNE+xCG5+g80jTqIHZ6QBR+p7kWHd6SHV1+tiqpzjD6ON1rCmGldOdfbBsJx43TWm1lxm5bck+4rordwh3rfwVud7B2Y8tkXIxY/j/sbtyiQqhmzcmhgk3WnelPnqt87615ryugUaBalv5P0WhXitBFlxK7xVP1Aa71W1ykIwRQdeu/nILZCLDn4CCXwb9LewK7Y8rbr0TOJ0wfLZdX/5JZKr5F09/T55RNT/cfnH6lsIlCsWQnmTvdrbObDco6ZIKRIDDMyyJFeeXUSVGNtoIsP/2/4IYqt6ET3yC9TlD4QxPeaCKKFX5aw== artur@ak-aeon"
    ];
  };

  # List packages installed in system profile.
  # You can use https://search.nixos.org/ to find more packages (and options).
  environment.systemPackages = with pkgs; [
    nano
    netcat-gnu
    wget
    git
    curl
    htop
    cifs-utils
    nfs-utils
    openjdk25.headless
    mcrcon
  ];

  # Some programs need SUID wrappers, can be configured further or are
  # started in user sessions.
  # programs.mtr.enable = true;
  # programs.gnupg.agent = {
  #   enable = true;
  #   enableSSHSupport = true;
  # };

  # List services that you want to enable:

  # Enable the OpenSSH daemon.
  services.openssh = {
    enable = true;
    settings.PermitRootLogin = "yes";
    settings.PasswordAuthentication = false;
    settings.KbdInteractiveAuthentication = false;
    extraConfig = "Include /home/artur/.ssh/sshd_config.d/*.conf";
  };

  users.users.root.openssh.authorizedKeys.keys = [ "ssh-rsa AAAAB3NzaC1yc2EAAAADAQABAAACAQDHBPoCDAyJXU/o9QUK52/4bHP+y5STiw6i5KnGJo7LcyubljHPPiyHRb+JwtZ2unCgZZ/DLsluEtqfKqmUEc3uaGISQvpac4i392bS0S89yJDYl2qfZ6/vpTURSGfXkjvYinc4iY0OpkCuiIqv/t5rYL8SigQKUtxZsEWUO3gpLk7b6I611UiElnhPAYL1GZDRHETT8EapoYLxP6h3Wn6xLQ8iS9xK2Mw+DRtuJSZRPrG1sjmLEUt9vCUWigDw/+iLdQ/rlUPEXgdfQ91wnhzaurVkvXsZBBCGEm1mha84zxYqFxbe3Nd1Sghx/gdxWN8KvOUe1EYMBCO1CRg20AaYBj9DNhLLGSYmV91u7ypqv7LbdzJnE2LNE+xCG5+g80jTqIHZ6QBR+p7kWHd6SHV1+tiqpzjD6ON1rCmGldOdfbBsJx43TWm1lxm5bck+4rordwh3rfwVud7B2Y8tkXIxY/j/sbtyiQqhmzcmhgk3WnelPnqt87615ryugUaBalv5P0WhXitBFlxK7xVP1Aa71W1ykIwRQdeu/nILZCLDn4CCXwb9LewK7Y8rbr0TOJ0wfLZdX/5JZKr5F09/T55RNT/cfnH6lsIlCsWQnmTvdrbObDco6ZIKRIDDMyyJFeeXUSVGNtoIsP/2/4IYqt6ET3yC9TlD4QxPeaCKKFX5aw== artur@ak-aeon" ];

  # Minecraft server
  services.minecraft-servers = {
    enable = true;
    eula = true;
    openFirewall = true;
    environmentFile = config.sops.templates."minecraft-rcon.env".path;

    servers.kaufmann = {
      enable = true;
      package = pkgs.fabricServers.fabric-26_3.override {
        jre_headless = pkgs.openjdk25_headless;
      };
      jvmOpts = "-Xms3G -Xmx3G";
      serverProperties = {
        server-port = 43000;
        difficulty = "easy";
        gamemode = "survival";
        max-players = 3;
        motd = "Kaufmanns Minecraft server, yeeeehaaaaaa";
        white-list = false;
        allow-cheats = false;
        simulation-distance = 6;
        view-distance = 10;
        enable-rcon = true;
        "rcon.password" = "@RCON_PASSWORD@";
      };

      symlinks = {
        "mods/lithium.jar" = pkgs.fetchurl {
          url = "https://cdn.modrinth.com/data/gvQqBUqZ/versions/Lal8mJGR/lithium-fabric-0.26.4%2Bmc26.3.jar";
          sha512 = "033f85813b0bcafe848a55dd741b9b1a30685dcdf774a922507bf63716b16bfd0fc12856ffc4ca3c76a36f6dc73310a7dfdc4b6dc9e35c21a4482627b1d30b85";
        };
        "mods/ferritecore.jar" = pkgs.fetchurl {
          url = "https://cdn.modrinth.com/data/uXXizFIs/versions/d5ddUdiB/ferritecore-9.0.0-fabric.jar";
          sha512 = "d81fa97e11784c19d42f89c2f433831d007603dd7193cee45fa177e4a6a9c52b384b198586e04a0f7f63cd996fed713322578bde9a8db57e1188854ae5cbe584";
        };
        "mods/chunky.jar" = pkgs.fetchurl {
          url = "https://cdn.modrinth.com/data/fALzjamp/versions/86FKD9qx/Chunky-Fabric-1.5.66.jar";
          sha512 = "6f0323daa69d61bd3b3fbe9d8b713664d9b7c69182183f8dcff6362b43783639778a96e32215dbfd329588f06b60a5d93656dbb1d391c660db203482aa972d5e";
        };
        "mods/fabric-api.jar" = pkgs.fetchurl {
          url = "https://cdn.modrinth.com/data/P7dR8mSH/versions/lPHkrIVF/fabric-api-0.167.0%2B26.3.jar";
          sha512 = "c01532a9a46ae90f83fb57de265e884bbb46106a844e6d9db21d08d1713f360e0a987255d5d965697465fe3910798af6c5dcf64ed3d34e85064ca41b7bff3d20";
        };
      };
    };
  };

  # Minecraft backup service
  systemd.services.minecraft-backup-kaufmann = {
    description = "Backup der Minecraft-Welt kaufmann";
    path = with pkgs; [ mcrcon gnutar gzip findutils coreutils ];
    serviceConfig.EnvironmentFile = config.sops.templates."minecraft-rcon.env".path;
    script = ''
      set -euo pipefail
      BACKUP_DIR="/var/backups/minecraft/kaufmann"
      mkdir -p "$BACKUP_DIR"

      # Auto-Save kurz pausieren und laufende Chunks sauber speichern
      mcrcon -H 127.0.0.1 -P 25575 -p "$RCON_PASSWORD" "save-off" "save-all flush" || true
      trap 'mcrcon -H 127.0.0.1 -P 25575 -p "$RCON_PASSWORD" "save-on" || true' EXIT
      sleep 2

      # Welt-Ordner als Archiv sichern
      tar -czf "$BACKUP_DIR/world-$(date +%Y-%m-%d_%H-%M).tar.gz" \
        -C /srv/minecraft/kaufmann world

      # Backups älter als 7 Tage aufräumen
      find "$BACKUP_DIR" -type f -name "world-*.tar.gz" -mtime +7 -delete
    '';
  };

  systemd.timers.minecraft-backup-kaufmann = {
    description = "Tägliches Backup der Minecraft-Welt kaufmann";
    wantedBy = [ "timers.target" ];
    timerConfig = {
      OnCalendar = "04:00";
      Persistent = true;
    };
  };

  # Open ports in the firewall.
  # networking.firewall.allowedTCPPorts = [ ... ];
  # networking.firewall.allowedUDPPorts = [ ... ];
  # Or disable the firewall altogether.
  networking.firewall.enable = false;

  # Copy the NixOS configuration file and link it from the resulting system
  # (/run/current-system/configuration.nix). This is useful in case you
  # accidentally delete configuration.nix.
  # system.copySystemConfiguration = true;

  # This option defines the first version of NixOS you have installed on this particular machine,
  # and is used to maintain compatibility with application data (e.g. databases) created on older NixOS versions.
  #
  # Most users should NEVER change this value after the initial install, for any reason,
  # even if you've upgraded your system to a new NixOS release.
  #
  # This value does NOT affect the Nixpkgs version your packages and OS are pulled from,
  # so changing it will NOT upgrade your system - see https://nixos.org/manual/nixos/stable/#sec-upgrading for how
  # to actually do that.
  #
  # This value being lower than the current NixOS release does NOT mean your system is
  # out of date, out of support, or vulnerable.
  #
  # Do NOT change this value unless you have manually inspected all the changes it would make to your configuration,
  # and migrated your data accordingly.
  #
  # For more information, see `man configuration.nix` or https://nixos.org/manual/nixos/stable/options#opt-system.stateVersion .
  system.stateVersion = "25.05"; # Did you read the comment?

}
