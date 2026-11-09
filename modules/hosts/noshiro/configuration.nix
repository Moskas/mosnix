{ self, inputs, ... }:

{
  flake.nixosConfigurations.noshiro = inputs.nixpkgs.lib.nixosSystem {
    modules = [
      self.nixosModules.noshiro
    ];
  };
  flake.nixosModules.noshiro = { pkgs, lib, ... }: {
    imports = [
      inputs.stylix.nixosModules.stylix
      inputs.t480.nixosModules.default
      inputs.nixos-hardware.nixosModules.lenovo-thinkpad-t480
      inputs.nixos-hardware.nixosModules.common-gpu-intel
      self.nixosModules.commonWorkstation
      self.nixosModules.ddcutil
      self.nixosModules.gaming
      self.nixosModules.moonlight
      self.nixosModules.laptop
      self.nixosModules.graphical
      self.nixosModules.secureboot
      self.nixosModules.stylixConfig
      self.nixosModules.vm-test
    ];

    moskas = {
      colorscheme = "solarized-dark";
      fonts.sizes = {
        desktop = 12;
        terminal = 12;
        popups = 12;
        applications = 12;
      };
    };

    # Render games below native and upscale on the iGPU (pair with -w/-h per game)
    programs.gamescope.args = [
      "-F"
      "fsr"
    ];

    # intel_pstate's performance governor pins every core at max turbo; powersave still boosts
    # on demand under HWP, and EPP only takes effect with powersave
    services.tlp.settings = {
      CPU_SCALING_GOVERNOR_ON_AC = lib.mkForce "powersave";
      CPU_ENERGY_PERF_POLICY_ON_AC = "balance_performance";
    };

    # throttled's stock config lets this 15W chip draw 44W sustained on AC and run to 95C;
    # cap it at 25W and 85C. The file replaces the stock one, so every section is required.
    services.throttled.extraConfig = ''
      [GENERAL]
      Enabled: True
      Sysfs_Power_Path: /sys/class/power_supply/AC*/online
      Autoreload: True

      [BATTERY]
      Update_Rate_s: 30
      PL1_Tdp_W: 29
      PL1_Duration_s: 28
      PL2_Tdp_W: 44
      PL2_Duration_S: 0.002
      Trip_Temp_C: 85
      cTDP: 0
      Disable_BDPROCHOT: False

      [AC]
      Update_Rate_s: 5
      PL1_Tdp_W: 25
      PL1_Duration_s: 28
      PL2_Tdp_W: 35
      PL2_Duration_S: 0.002
      Trip_Temp_C: 85
      cTDP: 0
      Disable_BDPROCHOT: False

      [UNDERVOLT.BATTERY]
      CORE: 0
      GPU: 0
      CACHE: 0
      UNCORE: 0
      ANALOGIO: 0

      [UNDERVOLT.AC]
      CORE: 0
      GPU: 0
      CACHE: 0
      UNCORE: 0
      ANALOGIO: 0
    '';

    services.fingerprint06cb009a = {
      enable = true;
      backend = "python-validity";
    };

    security.pam = {
      services = {
        sudo.fprintAuth = true;
        ly.fprintAuth = true;
      };
    };

    # open-fprintd ships a suspend hook (open-fprintd-suspend.service) that tells
    # the driver to cleanly release the sensor before sleep, but nixpkgs'
    # systemd.packages doesn't process a unit's own [Install] section, so it's
    # never pulled in unless we do it ourselves.
    systemd.targets =
      lib.genAttrs [ "suspend" "hibernate" "hybrid-sleep" "suspend-then-hibernate" ]
        (_: {
          wants = [ "open-fprintd-suspend.service" ];
        });

    # python-validity's own dbus service holds a libusb handle to the sensor that
    # goes stale across suspend (the USB device re-enumerates on resume). Its
    # matching "resume" hook (open-fprintd-resume.service) tries to fix this via
    # a graceful D-Bus Resume() call, but python-validity doesn't implement that
    # RPC in a way that actually reopens the device - it just crashes trying to
    # use the dead handle (usb.core.USBError: [Errno 19] No such device). The
    # only reliable fix is to force the driver process to restart so it opens
    # the sensor fresh.
    systemd.services.python-validity-resume = {
      description = "Restart python-validity to reopen the fingerprint sensor after resume";
      after = [
        "suspend.target"
        "hibernate.target"
        "hybrid-sleep.target"
        "suspend-then-hibernate.target"
      ];
      wantedBy = [
        "suspend.target"
        "hibernate.target"
        "hybrid-sleep.target"
        "suspend-then-hibernate.target"
      ];
      serviceConfig = {
        Type = "oneshot";
        ExecStartPre = "${pkgs.systemd}/bin/udevadm settle";
        ExecStart = "${pkgs.systemd}/bin/systemctl restart python3-validity.service open-fprintd.service";
      };
    };

    networking.hostName = "noshiro";
  };
}
