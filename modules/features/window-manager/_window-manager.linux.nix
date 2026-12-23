{ inputs, helpers }:
{ pkgs, config, ... }:
let
  kittyScratchpad = pkgs.writeShellApplication {
    name = "kitty-scratchpad";
    runtimeInputs = [
      pkgs.jq
      pkgs.kitty
      pkgs.nirius
    ];
    text = ''
      match='^kitty-scratchpad$'

      exists() {
        niri msg --json windows | jq -e 'any(.[]; .app_id == "kitty-scratchpad")' >/dev/null
      }

      center() {
        id=$(niri msg --json windows | jq -r '[.[] | select(.app_id == "kitty-scratchpad")][0].id')
        niri msg action center-window --id "$id"
      }

      if nirius scratchpad-show --app-id "$match"; then
        center
      elif exists; then
        nirius scratchpad-toggle --app-id "$match"
      else
        kitty --class kitty-scratchpad &
        for _ in $(seq 50); do
          exists && break
          sleep 0.1
        done
        nirius scratchpad-toggle --app-id "$match"
        nirius scratchpad-show --app-id "$match"
        center
      fi
    '';
  };

  # niri's XWayland (xwayland-satellite) never publishes the EWMH
  # _NET_CLIENT_LIST root property, so X11 clients that locate their own
  # window through it break. The Ankama ScreenManager plugin (Dofus 3) is one:
  # its display callbacks fail to register, options loading then reads an empty
  # display list and the game dies with "Exception has been thrown by the
  # target of an invocation". Publish the property from here instead. The
  # helper exits immediately when a real window manager advertises it.
  ewmhClientList = pkgs.stdenv.mkDerivation {
    pname = "ewmh-client-list";
    version = "0.1.0";

    src = pkgs.writeText "ewmh-client-list.c" ''
      #include <X11/Xlib.h>
      #include <X11/Xatom.h>
      #include <stdio.h>
      #include <stdlib.h>

      static Display *dpy;
      static Window root;
      static Atom client_list, client_list_stacking, supported;

      /* Publish the mapped, non-override-redirect top-level windows. */
      static void publish(void) {
        Window root_ret, parent_ret, *children = NULL;
        unsigned int count = 0;
        if (!XQueryTree(dpy, root, &root_ret, &parent_ret, &children, &count))
          return;

        Window *list = calloc(count + 1, sizeof(Window));
        unsigned int kept = 0;
        for (unsigned int i = 0; i < count; i++) {
          XWindowAttributes attrs;
          if (!XGetWindowAttributes(dpy, children[i], &attrs))
            continue;
          if (attrs.map_state != IsViewable || attrs.override_redirect)
            continue;
          list[kept++] = children[i];
        }
        if (children)
          XFree(children);

        XChangeProperty(dpy, root, client_list, XA_WINDOW, 32, PropModeReplace,
                        (unsigned char *)list, (int)kept);
        XChangeProperty(dpy, root, client_list_stacking, XA_WINDOW, 32,
                        PropModeReplace, (unsigned char *)list, (int)kept);
        XFlush(dpy);
        free(list);
      }

      /* True when a window manager already owns the property. */
      static int managed_elsewhere(void) {
        Atom type;
        int format;
        unsigned long count = 0, remaining = 0;
        unsigned char *data = NULL;
        if (XGetWindowProperty(dpy, root, supported, 0, 4096, False, XA_ATOM,
                               &type, &format, &count, &remaining,
                               &data) != Success)
          return 0;

        int found = 0;
        for (unsigned long i = 0; i < count; i++)
          if (((Atom *)data)[i] == client_list)
            found = 1;
        if (data)
          XFree(data);
        return found;
      }

      int main(void) {
        dpy = XOpenDisplay(NULL);
        if (!dpy) {
          fputs("ewmh-client-list: cannot open display\n", stderr);
          return 1;
        }
        root = DefaultRootWindow(dpy);
        client_list = XInternAtom(dpy, "_NET_CLIENT_LIST", False);
        client_list_stacking =
            XInternAtom(dpy, "_NET_CLIENT_LIST_STACKING", False);
        supported = XInternAtom(dpy, "_NET_SUPPORTED", False);

        if (managed_elsewhere()) {
          XCloseDisplay(dpy);
          return 0;
        }

        XSelectInput(dpy, root, SubstructureNotifyMask);
        publish();

        for (;;) {
          XEvent event;
          XNextEvent(dpy, &event);
          switch (event.type) {
            case MapNotify:
            case UnmapNotify:
            case DestroyNotify:
            case ReparentNotify:
            case CirculateNotify:
              publish();
              break;
            default:
              break;
          }
        }
      }
    '';

    dontUnpack = true;

    buildInputs = [
      pkgs.libx11
      pkgs.xorgproto
    ];

    buildPhase = ''
      runHook preBuild
      $CC -O2 -o ewmh-client-list $src -lX11
      runHook postBuild
    '';

    installPhase = ''
      runHook preInstall
      install -Dm755 ewmh-client-list $out/bin/ewmh-client-list
      runHook postInstall
    '';
  };
in
{

  imports = [
    inputs.niri.homeModules.niri
  ];

  home.packages = with pkgs; [
    xwayland-satellite
    nirius
  ];

  home.file."${helpers.mkConfigPath config "/wallpapers"}" = {
    source = helpers.mkAssetsPath "/wallpapers";
    recursive = true;
  };

  systemd.user.services.ewmh-client-list = {
    Unit = {
      Description = "Publish EWMH _NET_CLIENT_LIST for XWayland clients";
      After = [ "graphical-session.target" ];
      PartOf = [ "graphical-session.target" ];
    };
    Service = {
      ExecStart = "${ewmhClientList}/bin/ewmh-client-list";
      Restart = "on-failure";
      # xwayland-satellite may not be listening yet when the session starts.
      RestartSec = "2s";
    };
    Install = {
      WantedBy = [ "default.target" ];
    };
  };

  programs.niri = {
    enable = true;
    package = pkgs.niri;

    settings = {
      debug = {
        honor-xdg-activation-with-invalid-serial = true;
      };

      hotkey-overlay = {
        skip-at-startup = true;
        hide-not-bound = true;
      };

      spawn-at-startup = [
        {
          command = [ "niriusd" ];
        }
        {
          command = [
            "steam"
            "-silent"
          ];
        }
      ];

      prefer-no-csd = true;

      # Input device configuration
      input = {
        keyboard = {
          numlock = true;
          xkb = {
            layout = "us";
            variant = "altgr-intl";
            options = "caps:escape";
          };
        };

        touchpad = {
          tap = true;
          dwt = true;
          natural-scroll = true;
        };

        # Mouse settings (defaults)
        mouse = { };

        # Trackpoint settings (defaults)
        trackpoint = { };
      };

      # Layout settings
      layout = {
        gaps = 16;
        center-focused-column = "on-overflow";
        background-color = "transparent";

        preset-column-widths = [
          { proportion = 1.0 / 3.0; }
          { proportion = 1.0 / 2.0; }
          { proportion = 2.0 / 3.0; }
        ];

        default-column-width = {
          proportion = 0.5;
        };

        focus-ring = {
          enable = true;
          active = {
            color = "#7C6F64";
          };
        };

        shadow = {
          enable = false;
        };
      };

      # workspaces = {
      #   "01-main" = {
      #     name = "main";
      #     open-on-output = "eDP-1";
      #   };
      #   "02-secondary" = {
      #     name = "secondary";
      #     open-on-output = "eDP-1";
      #   };
      #   "03-stream" = {
      #     name = "stream";
      #     open-on-output = "eDP-1";
      #   };
      #   "04-misc" = {
      #     name = "misc";
      #     open-on-output = "eDP-1";
      #   };
      #   "05-scratch" = {
      #     name = "scratch";
      #     open-on-output = "eDP-1";
      #   };
      # };

      # Hotkey overlay
      hotkey-overlay = { };

      # Screenshot path
      screenshot-path = "~/Pictures/Screenshots/Screenshot from %Y-%m-%d %H-%M-%S.png";

      # Window rules
      window-rules = [
        {
          geometry-corner-radius =
            let
              radius = 12.0;
            in
            {
              bottom-left = radius;
              bottom-right = radius;
              top-left = radius;
              top-right = radius;
            };
          clip-to-geometry = true;
        }

        {
          matches = [
            {
              app-id = "steam";
              title = "^notificationtoasts_[0-9]+_desktop$";
            }
          ];
          default-floating-position = {
            x = 10;
            y = 10;
            relative-to = "bottom-right";
          };
        }

        {
          matches = [
            { app-id = "Emulator"; }
          ];
          open-floating = true;
        }

        {
          matches = [
            { app-id = "^kitty-scratchpad$"; }
          ];
          open-floating = true;
        }

        # Dux Files open/save dialogs (distinct app-id from the file
        # manager itself, so they float without a Wayland parent).
        {
          matches = [
            { app-id = "^dev\\.duxlabs\\.files\\.chooser$"; }
          ];
          open-floating = true;
        }

        # Picture-in-picture. Chromium titles the PiP window "Picture in
        # picture" but leaves its app-id empty, so match the title only.
        {
          matches = [
            { title = "^[Pp]icture[- ]in[- ][Pp]icture$"; }
          ];
          open-floating = true;
        }
      ];

      # Keybindings
      binds = {
        # Show hotkey overlay
        "Mod+Shift+Slash".action.show-hotkey-overlay = [ ];

        # Scratchpad (nirius): show the kitty scratchpad, launching it if needed
        "Mod+Grave" = {
          hotkey-overlay.title = "Show kitty scratchpad";
          action.spawn = "${kittyScratchpad}/bin/kitty-scratchpad";
        };
        # Send the focused window to the scratchpad
        "Mod+Shift+Grave" = {
          hotkey-overlay.title = "Toggle focused window in scratchpad";
          action.spawn = [
            "nirius"
            "scratchpad-toggle"
          ];
        };

        # Launch programs
        "Mod+Return" = {
          hotkey-overlay.title = "Open kitty";
          action.spawn = "kitty";
        };
        "Mod+Space" = {
          hotkey-overlay.title = "Start launcher";
          action.spawn = [
            "vicinae"
            "toggle"
          ];
        };
        "Mod+N" = {
          hotkey-overlay.title = "Toggle DMS Notepad";
          action.spawn-sh = "dms ipc call notepad toggle";
        };
        "Mod+Alt+L" = {
          hotkey-overlay.title = "Lock the Screen: swaylock";
          action.spawn = "swaylock";
        };

        "XF86AudioRaiseVolume" = {
          allow-when-locked = true;
          action.spawn-sh = "wpctl set-volume @DEFAULT_AUDIO_SINK@ 0.05+ -l 1";
        };
        "XF86AudioLowerVolume" = {
          allow-when-locked = true;
          action.spawn-sh = "wpctl set-volume @DEFAULT_AUDIO_SINK@ 0.05-";
        };
        "XF86AudioMute" = {
          allow-when-locked = true;
          action.spawn-sh = "wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle";
        };
        "Shift+Mod+S" = {
          allow-when-locked = false;
          action.spawn-sh = "dms screenshot";

        };

        # "XF86MonBrightnessUp" = {
        #   allow-when-locked = true;
        #   action.spawn-sh = "noctalia-shell ipc call brightness increase";
        # };

        # "XF86MonBrightnessDown" = {
        #   allow-when-locked = true;
        #   action.spawn-sh = "noctalia-shell ipc call brightness decrease";
        # };

        # Media controls
        "XF86AudioPlay" = {
          allow-when-locked = true;
          action.spawn-sh = "playerctl play-pause";
        };
        "XF86AudioStop" = {
          allow-when-locked = true;
          action.spawn-sh = "playerctl stop";
        };
        "XF86AudioPrev" = {
          allow-when-locked = true;
          action.spawn-sh = "playerctl previous";
        };
        "XF86AudioNext" = {
          allow-when-locked = true;
          action.spawn-sh = "playerctl next";
        };

        # Overview
        "Mod+O" = {
          repeat = false;
          action.toggle-overview = [ ];
        };

        # Close window
        "Mod+Q" = {
          repeat = false;
          action.close-window = [ ];
        };

        "Mod+H".action.focus-column-left = [ ];
        "Mod+J".action.focus-window-down = [ ];
        "Mod+K".action.focus-window-up = [ ];
        "Mod+L".action.focus-column-right = [ ];

        # Move windows (vim keys)
        "Mod+Ctrl+H".action.move-column-left = [ ];
        "Mod+Ctrl+J".action.move-window-down = [ ];
        "Mod+Ctrl+K".action.move-window-up = [ ];
        "Mod+Ctrl+L".action.move-column-right = [ ];

        # First/Last column
        "Mod+Home".action.focus-column-first = [ ];
        "Mod+End".action.focus-column-last = [ ];
        "Mod+Ctrl+Home".action.move-column-to-first = [ ];
        "Mod+Ctrl+End".action.move-column-to-last = [ ];

        # Monitor focus (vim keys)
        "Mod+Shift+H".action.focus-monitor-left = [ ];
        "Mod+Shift+J".action.focus-monitor-down = [ ];
        "Mod+Shift+K".action.focus-monitor-up = [ ];
        "Mod+Shift+L".action.focus-monitor-right = [ ];

        # Move column to monitor (vim keys)
        "Mod+Shift+Ctrl+H".action.move-column-to-monitor-left = [ ];
        "Mod+Shift+Ctrl+J".action.move-column-to-monitor-down = [ ];
        "Mod+Shift+Ctrl+K".action.move-column-to-monitor-up = [ ];
        "Mod+Shift+Ctrl+L".action.move-column-to-monitor-right = [ ];

        # Workspace navigation
        "Mod+Page_Down".action.focus-workspace-down = [ ];
        "Mod+Page_Up".action.focus-workspace-up = [ ];
        "Mod+U".action.focus-workspace-down = [ ];
        "Mod+I".action.focus-workspace-up = [ ];

        # Move column to workspace
        "Mod+Ctrl+Page_Down".action.move-column-to-workspace-down = [ ];
        "Mod+Ctrl+Page_Up".action.move-column-to-workspace-up = [ ];
        "Mod+Ctrl+U".action.move-column-to-workspace-down = [ ];
        "Mod+Ctrl+I".action.move-column-to-workspace-up = [ ];

        # Move workspace
        "Mod+Shift+Page_Down".action.move-workspace-down = [ ];
        "Mod+Shift+Page_Up".action.move-workspace-up = [ ];
        "Mod+Shift+U".action.move-workspace-down = [ ];
        "Mod+Shift+I".action.move-workspace-up = [ ];

        # Workspace by number
        "Mod+1".action.focus-workspace = 1;
        "Mod+2".action.focus-workspace = 2;
        "Mod+3".action.focus-workspace = 3;
        "Mod+4".action.focus-workspace = 4;
        "Mod+5".action.focus-workspace = 5;
        "Mod+6".action.focus-workspace = 6;
        "Mod+7".action.focus-workspace = 7;
        "Mod+8".action.focus-workspace = 8;

        # Move column to workspace by number
        "Mod+Ctrl+1".action.move-column-to-workspace = 1;
        "Mod+Ctrl+2".action.move-column-to-workspace = 2;
        "Mod+Ctrl+3".action.move-column-to-workspace = 3;
        "Mod+Ctrl+4".action.move-column-to-workspace = 4;
        "Mod+Ctrl+5".action.move-column-to-workspace = 5;
        "Mod+Ctrl+6".action.move-column-to-workspace = 6;
        "Mod+Ctrl+7".action.move-column-to-workspace = 7;
        "Mod+Ctrl+8".action.move-column-to-workspace = 8;

        # Column management
        "Mod+BracketLeft".action.consume-or-expel-window-left = [ ];
        "Mod+BracketRight".action.consume-or-expel-window-right = [ ];
        "Mod+Comma".action.consume-window-into-column = [ ];
        "Mod+Period".action.expel-window-from-column = [ ];

        # Window sizing
        "Mod+R".action.switch-preset-column-width = [ ];
        "Mod+Shift+R".action.switch-preset-window-height = [ ];
        "Mod+Ctrl+R".action.reset-window-height = [ ];
        "Mod+F".action.maximize-column = [ ];
        "Mod+Shift+F".action.fullscreen-window = [ ];
        "Mod+Ctrl+F".action.expand-column-to-available-width = [ ];

        # Centering
        "Mod+C".action.center-column = [ ];
        "Mod+Ctrl+C".action.center-visible-columns = [ ];

        # Width/height adjustments
        "Mod+Minus".action.set-column-width = "-10%";
        "Mod+Equal".action.set-column-width = "+10%";
        "Mod+Shift+Minus".action.set-window-height = "-10%";
        "Mod+Shift+Equal".action.set-window-height = "+10%";

        # Floating
        "Mod+V".action.toggle-window-floating = [ ];
        "Mod+Shift+V".action.switch-focus-between-floating-and-tiling = [ ];

        # Follow mode: focused window follows you across workspaces (e.g. PiP)
        "Mod+Alt+P" = {
          hotkey-overlay.title = "Toggle follow mode (nirius)";
          action.spawn = [
            "nirius"
            "toggle-follow-mode"
          ];
        };

        # Tabbed display
        "Mod+W".action.toggle-column-tabbed-display = [ ];

        # Screenshots
        "Print".action.screenshot = [ ];
        "Ctrl+Print".action.screenshot-screen = [ ];
        "Alt+Print".action.screenshot-window = [ ];

        # Keyboard shortcuts inhibit toggle
        "Mod+Escape" = {
          allow-inhibiting = false;
          action.toggle-keyboard-shortcuts-inhibit = [ ];
        };

        # Quit
        "Mod+Shift+E".action.quit = [ ];
        "Ctrl+Alt+Delete".action.quit = [ ];

        # Power off monitors
        "Mod+Shift+P".action.power-off-monitors = [ ];
      };
    };
  };
}
