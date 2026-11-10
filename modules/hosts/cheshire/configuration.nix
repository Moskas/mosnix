{
  inputs,
  self,
  ...
}:
{
  flake.nixosConfigurations.cheshire = inputs.nixpkgs.lib.nixosSystem {
    modules = [
      inputs.stylix.nixosModules.stylix
      self.nixosModules.cheshire
      self.nixosModules.commonWorkstation
      self.nixosModules.ddcutil
      self.nixosModules.gaming
      self.nixosModules.graphical
      self.nixosModules.nvidia
      self.nixosModules.rgb
      self.nixosModules.stylixConfig
      self.nixosModules.sunshine
      self.nixosModules.vm-test
    ];
  };

  flake.nixosModules.cheshire =
    { config, pkgs, ... }:
    {
      boot = {
        loader = {
          systemd-boot = {
            enable = true;
            edk2-uefi-shell.enable = true;
            windows."11".efiDeviceHandle = "HD1b";
            configurationLimit = 20;
          };
        };
        # zenpower replaces k10temp and adds per-core voltage and package power readings
        extraModulePackages = [ config.boot.kernelPackages.zenpower ];
        # nct6775 exposes the board's fan and pump RPM through ASUS WMI but isn't autoloaded
        kernelModules = [
          "zenpower"
          "nct6775"
        ];
        blacklistedKernelModules = [ "k10temp" ];
      };

      environment.systemPackages = [ pkgs.lm_sensors ];

      powerManagement = {
        enable = true;
        cpuFreqGovernor = "powersave";
      };

      # amd-pstate-epp's AC default on desktops is the performance EPP, which holds clocks at max
      # even at idle; balance_performance still boosts fully under load
      systemd.services.cpu-epp = {
        description = "Set CPU energy performance preference";
        wantedBy = [ "multi-user.target" ];
        after = [ "cpufreq.service" ];
        serviceConfig.Type = "oneshot";
        script = ''
          for epp in /sys/devices/system/cpu/cpu*/cpufreq/energy_performance_preference; do
            echo balance_performance > "$epp"
          done
        '';
      };

      # gamemode's switch to the performance governor zeroes EPP, and amd-pstate keeps that zero
      # after switching back to powersave, so leave the governor alone
      programs.gamemode.settings.general.desiredgov = "powersave";

      # A 3070 loses a few percent at 200W against the 240W default while running much cooler.
      # Declared settings make /etc/lact/config.yaml read-only, so the GUI can't save changes.
      services.lact = {
        enable = true;
        settings = {
          version = 7;
          daemon = {
            log_level = "info";
            admin_group = "wheel";
            disable_clocks_cleanup = false;
          };
          apply_settings_timer = 5;
          gpus."10DE:2488-3842:4755-0000:0a:00.0" = {
            fan_control_enabled = false;
            power_cap = 200.0;
          };
        };
      };

      networking = {
        hostName = "cheshire";
      };

      # Preserve VRAM across suspend in a disk file; the RAM-backed default OOMs and kills the GPU.
      hardware.nvidia = {
        powerManagement.enable = true;
        moduleParams.nvidia.NVreg_TemporaryFilePath = "/var/tmp";
      };

      moskas.obs.cuda = true;

      home-manager.users.moskas = {
        imports = [
          self.homeModules.obs
          self.homeModules.brave
        ];

        wayland.windowManager.niri.settings._children = [
          {
            output = {
              _args = [ "Acer Technologies XB253Q TH5EE0058521" ];
              mode = "1920x1080@143.981";
            };
          }
        ];
      };
    };
}
