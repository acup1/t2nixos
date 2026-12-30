{
  config,
  lib,
  pkgs,
  ...
}: let
  # Use the upstream kernel manifest that pins the Linux source and matching T2 patches.
  nixosHardware = builtins.fetchTarball {
    url = "https://github.com/NixOS/nixos-hardware/archive/97a30ee0974b815496bec7b136af6b945bd65aef.tar.gz";
    sha256 = "sha256-0mlYwyAv7lUDD6HBgPMqBXjMcIfIZBsLryNnkspeIGs=";
  };
  bundledFirmware = ./firmware/brcm;
  cfg = config.hardware.apple-t2;

  localFirmware = pkgs.runCommand "apple-t2-local-firmware" {
    src = builtins.path {
      path = cfg.localFirmware;
      name = "apple-t2-firmware";
    };
  } ''
    install -d "$out/lib/firmware/brcm"
    cp -RL "$src/." "$out/lib/firmware/brcm/"
  '';

  packagedFirmware = pkgs.runCommand "apple-t2-broadcom-firmware" {
    # Same firmware revision and NAR hash as nixos-kait2en.
    broadcomSource = pkgs.fetchFromGitHub {
      owner = "RNGDesign";
      repo = "t2-apple-fw";
      rev = "d25434275e67a4230f1c5d27f0e32a41fb5de404";
      hash = "sha256-Q0/JWiCHi+OjiYXXDyLIcU5hrIa/K1Zq5Fkbeg5TLb4=";
    };
    # The source above lacks the BCM4355 C1 files used by MacBook Air models.
    hawaiiArchive = pkgs.fetchurl {
      url = "https://github.com/NoaHimesaka1873/apple-bcm-firmware/releases/download/v14.0/apple-bcm-firmware-14.0-1-any.pkg.tar.zst";
      hash = "sha256-8s1H2eP7lljxaZey2azjAztXkluMbd2GzMPQfQw+lVk=";
    };
    nativeBuildInputs = [pkgs.libarchive pkgs.zstd];
  } ''
    firmwareDir="$out/lib/firmware/brcm"
    install -d "$firmwareDir"
    install -m 0644 "$broadcomSource"/brcmfmac* "$broadcomSource"/brcmbt* "$firmwareDir/"
    bsdtar -xf "$hawaiiArchive" -C "$firmwareDir" --strip-components 4 \
      --include 'usr/lib/firmware/brcm/brcmfmac4355c1-pcie.*'
    test -s "$firmwareDir/brcmfmac4355c1-pcie.apple,hawaii.bin"
  '';
in {
  imports = ["${nixosHardware}/apple/t2"];

  options.hardware.apple-t2.swapModifierKeys = lib.mkOption {
    type = lib.types.bool;
    default = true;
    description = "Swap Fn with left Control and both Option keys with Command on keyboards handled by hid_apple.";
  };

  options.hardware.apple-t2.localFirmware = lib.mkOption {
    type = lib.types.nullOr lib.types.path;
    default =
      if builtins.pathExists bundledFirmware && builtins.readDir bundledFirmware != {}
      then bundledFirmware
      else null;
    defaultText = lib.literalMD "`./firmware/brcm` if populated, otherwise `null`";
    description = "Local Broadcom Wi-Fi and Bluetooth firmware directory to use in place of the pinned downloads.";
  };

  config = {
    assertions = [
      {
        assertion = pkgs.stdenv.hostPlatform.system == "x86_64-linux";
        message = "The Apple T2 module requires x86_64-linux.";
      }
    ];

    hardware.apple.touchBar.enable = lib.mkDefault true;
    services.libinput.enable = lib.mkDefault true;

    # Apply the layout as soon as the keyboard appears in the initrd.
    boot.kernelParams = lib.optionals cfg.swapModifierKeys [
      "hid_apple.swap_fn_leftctrl=1"
      "hid_apple.swap_opt_cmd=1"
    ];

    # The driver may already be loaded during a live switch.
    system.activationScripts.appleT2Keyboard.text = ''
      for param in /sys/module/hid_apple/parameters/{swap_fn_leftctrl,swap_opt_cmd}; do
        if [ -w "$param" ]; then
          echo ${if cfg.swapModifierKeys then "1" else "0"} > "$param"
        fi
      done
    '';

    # Resume can recreate the DRM device without recreating the input device.
    systemd.services.tiny-dfr = lib.mkIf config.hardware.apple.touchBar.enable {
      wantedBy = ["dev-tiny_dfr_display.device"];
    };

    # A fast display reset during S3 can stop tiny-dfr without a new start job.
    powerManagement.resumeCommands = lib.mkIf config.hardware.apple.touchBar.enable ''
      ${config.systemd.package}/bin/systemctl --no-block start tiny-dfr.service
    '';

    services.pipewire = {
      enable = lib.mkDefault true;
      alsa.enable = lib.mkDefault true;
      pulse.enable = lib.mkDefault (!config.services.pulseaudio.enable);

      # t2bce_audio maps the capture buffer through the wrong DMA device.
      wireplumber.extraConfig."91-apple-t2-microphone"."monitor.alsa.rules" = [
        {
          matches = [
            {
              "media.class" = "Audio/Source";
              "alsa.card_name" = "Apple T2 Audio";
              "alsa.name" = "Digital Mic";
            }
          ];
          actions.update-props."api.alsa.disable-mmap" = true;
        }
      ];
    };
    security.rtkit.enable = lib.mkDefault config.services.pipewire.enable;

    hardware.firmware = lib.optional (!cfg.firmware.enable) (
      if cfg.localFirmware != null then localFirmware else packagedFirmware
    );
    nixpkgs.config = lib.mkIf cfg.firmware.enable {
      allowUnfreePackages = ["brcm-firmware"];
    };
  };
}
