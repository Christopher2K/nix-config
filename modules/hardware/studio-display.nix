{ config, ... }:
let
  username = config.flake.username;
in
{
  flake.modules.nixos.studioDisplay =
    { pkgs, ... }:
    {
      environment.systemPackages = [ pkgs.asdbctl ];

      # Apple Studio Displays use USB HID interface 7 rather than DDC/CI for
      # brightness. Direct ownership avoids relying on logind ACL propagation.
      services.udev.extraRules = ''
        SUBSYSTEM=="hidraw", KERNEL=="hidraw*", ATTRS{idVendor}=="05ac", ATTRS{idProduct}=="1114", ENV{ID_USB_INTERFACE_NUM}=="07", OWNER="${username}", MODE="0600"
        SUBSYSTEM=="hidraw", KERNEL=="hidraw*", ATTRS{idVendor}=="05ac", ATTRS{idProduct}=="1116", ENV{ID_USB_INTERFACE_NUM}=="07", OWNER="${username}", MODE="0600"
        SUBSYSTEM=="hidraw", KERNEL=="hidraw*", ATTRS{idVendor}=="05ac", ATTRS{idProduct}=="1118", ENV{ID_USB_INTERFACE_NUM}=="07", OWNER="${username}", MODE="0600"
      '';
    };
}
