# Desktop images

The XFCE, bspwm and Cheip OS images show their desktop on the phone's own screen, through
[Zygone](https://github.com/ravindu644/zygone). There is nothing to install or set up in the container.

## Turn it on

1. **Install Zygone** on the phone, as in its
   [Getting started](https://github.com/ravindu644/zygone/blob/main/docs/INSTALL.md#install). It needs Android
   10 or newer. Its app brings the desktop back after you went to Android, so take that too.
2. **Give the container the screen.** In Droidspaces, open the container's menu, **Edit configuration**, and
   turn on **Zygone display** under **Integration & hardware**. Then **Save changes**. The switch came with
   Droidspaces 8.0.0: an older one needs
   [a bind mount](https://github.com/ravindu644/zygone/blob/main/docs/DESKTOPS.md#the-bind-mount-by-hand).
3. **Start the container.** The desktop comes up with it. Hold Volume Down to go back to Android.

With the switch off, or on a Linux host, the container boots as usual, with no desktop.

Next:

- **It runs as root,** except Cheip OS. [Users](USERS.md#boot-the-desktop-as-that-user) puts it on a user of your own.
- **The CPU draws it,** except Cheip OS. [GPU](GPU.md) has the way to the phone's GPU.
- **Touch, mouse, keyboard, rotation and size** are Zygone's: see its
  [Touch, mouse and keyboard](https://github.com/ravindu644/zygone/blob/main/docs/INPUT.md).

> [!WARNING]
> While the desktop is shown, its volume is the phone's, and 100 % is as loud as the phone goes. Turn it down before the
> first sound.

## The images

| Image | Desktop | Its service |
|---|---|---|
| `Debian-13-XFCE`, `Kali-Linux-XFCE`, `Ubuntu-24.04-XFCE` | XFCE | `zygone-xfce` |
| `Arch-bspwm-Kernel-5.10-and-up`, `Ubuntu-24.04-bspwm` | [bspwm](BSPWM.md) | `zygone-bspwm` |
| `Alpine-Cheip-OS` | [Cheip OS](CHEIP.md) | `zygone-cheip` |

Debian XFCE and Arch bspwm ran on a phone in December 2026. The other XFCE and bspwm images are built from the
same parts and were not tried on one yet, and neither was Cheip OS. If you run one,
[say how it went](https://github.com/Droidspaces/Droidspaces-rootfs-builder/issues).

## The services

These are the systemd ones, for XFCE and bspwm. Cheip OS has [one for OpenRC](CHEIP.md#the-service).

- **`zygone-xfce` or `zygone-bspwm`** runs the desktop and starts PulseAudio.
- **`zygone-x`** runs Xwayland for it, the X server on Zygone's screen. The two start and stop together.
- **A `.path` unit** named like the desktop starts it when Zygone comes up while the container already runs.

A logout gives the phone back to Android, and the desktop stays down until you start it again. In the app's
**Terminal**, as root:

```sh
systemctl restart zygone-xfce     # XFCE
systemctl restart zygone-bspwm    # bspwm
```

When it does not come up, `journalctl -u zygone-x -u zygone-xfce` (or `-u zygone-bspwm`) says why, and
Zygone's [Troubleshooting](https://github.com/ravindu644/zygone/blob/main/docs/TROUBLESHOOTING.md#the-screen)
has the usual causes.

## Environment variables

Droidspaces writes the container's **Environment variables** from the app into `/run/droidspaces.env` at every
start. Who reads them:

| Where | Gets them |
|---|---|
| The app's **Terminal** and SSH | All of them, in a login shell |
| The desktop's services | `DESKTOP_USER` only |
| A terminal in the desktop | None, until you load them |

So a GPU driver's variables do nothing for the desktop when you put them in the app. They go into the
service's own file, as on [GPU](GPU.md#where-the-settings-go).

To try a variable on one program, load the file in a terminal in the desktop and start the program there:

```sh
. /run/droidspaces.env
glxgears -info
```

---

Previous: [Users](USERS.md) | Next: [GPU](GPU.md)
