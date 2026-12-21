{
  flake.modules.nixos.laptop =
    { config, lib, ... }:
    {
      powerManagement = {
        enable = true;
        powertop = {
          enable = true;
          # powertop --auto-tune enables autosuspend on every USB device,
          # so reapply the udev rule below after it runs.
          postStart = "${lib.getExe' config.systemd.package "udevadm"} trigger -c bind -s usb -a idVendor=046d";
        };
      };

      # Logitech receivers lag for seconds when waking from autosuspend.
      services.udev.extraRules = ''
        ACTION=="bind", SUBSYSTEM=="usb", ATTR{idVendor}=="046d", TEST=="power/control", ATTR{power/control}="on"
      '';
    };
}
