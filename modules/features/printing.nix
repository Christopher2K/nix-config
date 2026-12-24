{
  flake.modules.nixos.printing =
    { pkgs, ... }:
    {
      services.printing = {
        enable = true;
        drivers = with pkgs; [
          gutenprint
          hplip
          brlaser
        ];
      };

      # Network printer discovery (IPP Everywhere / DNS-SD) over mDNS.
      services.avahi = {
        enable = true;
        nssmdns4 = true;
        openFirewall = true;
      };

      systemd.services.avahi-daemon-clean-stale-pid = {
        description = "Remove stale avahi-daemon pid file";
        serviceConfig = {
          Type = "oneshot";
          RemainAfterExit = true;
          ExecStart = "${pkgs.bash}/bin/bash -c 'if [ -f /run/avahi-daemon/pid ] && ! kill -0 \"$(cat /run/avahi-daemon/pid)\" 2>/dev/null; then rm -f /run/avahi-daemon/pid; fi'";
        };
      };

      systemd.services.avahi-daemon = {
        requires = [ "avahi-daemon-clean-stale-pid.service" ];
        after = [ "avahi-daemon-clean-stale-pid.service" ];
      };
    };
}
