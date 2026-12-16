{
  inputs,
  config,
  ...
}:
let
  helpers = config.flake.helpers;
  username = config.flake.username;
  sunshineTcpPorts = [
    47984
    47989
    47990
    48010
  ];
  sunshineUdpPorts = [
    47998
    47999
    48000
    48002
    48010
  ];
in
{
  flake.modules.nixos.remote-access = { pkgs, ... }: {
    environment.systemPackages = [
      inputs.pippin.packages.${pkgs.system}.default
    ];
    hardware.uinput.enable = true;

    users.users.${username}.extraGroups = [ "uinput" ];

    services.tailscale.enable = true;

    services.sunshine = {
      enable = true;
      # Niri is not a wlroots compositor, so use DRM/KMS capture rather than
      # depending on a portal picker for every Moonlight connection.
      capSysAdmin = true;
    };

    # PAM lets wayvnc use the local account password without storing a VNC
    # password in the world-readable Nix store.
    security.pam.services.wayvnc = { };

    services.openssh = {
      enable = true;
      openFirewall = true;
      settings = {
        PermitRootLogin = "no";
      };
    };

    # Remote desktop services are only reachable on the tailnet and LAN.
    networking.firewall.interfaces.tailscale0 = {
      allowedTCPPorts = [ 5900 ] ++ sunshineTcpPorts;
      allowedUDPPorts = sunshineUdpPorts;
    };

    networking.firewall.interfaces.enp9s0 = {
      # T3 Code server and VNC/Sunshine for direct pairing.
      allowedTCPPorts = [
        3773
        5900
      ]
      ++ sunshineTcpPorts;
      allowedUDPPorts = sunshineUdpPorts;
    };
  };

  flake.modules.darwin.remote-access = {
    services.tailscale.enable = true;
  };

  flake.modules.homeManager.remote-access =
    { pkgs, config, ... }:
    let
      wlUinputProxy = pkgs.rustPlatform.buildRustPackage {
        pname = "wl-uinput-proxy";
        version = "0.0.4";
        src = inputs.wl-uinput-proxy;

        cargoLock.lockFile = "${inputs.wl-uinput-proxy}/Cargo.lock";

        nativeBuildInputs = [ pkgs.pkg-config ];
        buildInputs = [ pkgs.libxkbcommon ];

        meta = {
          description = "Wayland virtual keyboard and pointer proxy using uinput";
          homepage = "https://github.com/pgaskin/wl-uinput-proxy";
          license = pkgs.lib.licenses.mit;
          platforms = pkgs.lib.platforms.linux;
          mainProgram = "wl-uinput-proxy";
        };
      };
      wayvncKey = "${config.home.homeDirectory}/.local/share/wayvnc/rsa_key.pem";
      wayvncTlsKey = "${config.home.homeDirectory}/.local/share/wayvnc/tls_key.pem";
      wayvncCertificate = "${config.home.homeDirectory}/.local/share/wayvnc/tls_cert.pem";
      wayvncKeygen = pkgs.writeShellScript "wayvnc-keygen" ''
        directory="$HOME/.local/share/wayvnc"
        key="$directory/rsa_key.pem"
        tls_key="$directory/tls_key.pem"
        certificate="$directory/tls_cert.pem"
        mkdir -p "$directory"
        chmod 700 "$directory"
        umask 077
        if [ ! -s "$key" ]; then
          ${pkgs.openssl}/bin/openssl genrsa -traditional -out "$key" 2048
        fi
        # RootShell supports VeNCrypt X.509 TLS rather than WayVNC's RSA-AES.
        if [ ! -s "$tls_key" ] || [ ! -s "$certificate" ]; then
          ${pkgs.openssl}/bin/openssl req -x509 -newkey rsa:2048 -noenc \
            -days 3650 -subj "/CN=nixstation" \
            -addext "subjectAltName=DNS:nixstation,DNS:nixstation.local,IP:192.168.1.11" \
            -keyout "$tls_key" -out "$certificate"
        fi
      '';
    in
    {
      home.packages = [
        pkgs.wayvnc
        wlUinputProxy
      ];

      home.file."${helpers.mkConfigPath config "/wayvnc/config"}".text = ''
        address=0.0.0.0
        port=5900
        enable_auth=true
        enable_pam=true
        rsa_private_key_file=${wayvncKey}
        private_key_file=${wayvncTlsKey}
        certificate_file=${wayvncCertificate}
        xkb_layout=us
        xkb_variant=altgr-intl
        xkb_options=caps:escape
      '';

      systemd.user.services.wayvnc = {
        Unit = {
          Description = "WayVNC server";
          After = [ "graphical-session.target" ];
          PartOf = [ "graphical-session.target" ];
        };
        Service = {
          ExecStartPre = "${wayvncKeygen}";
          # Niri's native virtual input has keyboard and scrolling issues;
          # wl-uinput-proxy translates them through the already-enabled uinput.
          ExecStart = "${wlUinputProxy}/bin/wl-uinput-proxy ${pkgs.wayvnc}/bin/wayvnc --max-fps=60";
          Restart = "on-failure";
          RestartSec = "2s";
        };
        Install = {
          WantedBy = [ "graphical-session.target" ];
        };
      };
    };
}
