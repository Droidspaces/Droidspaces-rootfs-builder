# Desktop images

The XFCE and bspwm images show their desktop on the phone's own screen, through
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

- **It runs as root.** [Users](USERS.md#boot-the-desktop-as-that-user) puts it on a user of your own.
- **The CPU draws it.** [GPU](GPU.md) has the one line that puts it on the phone's GPU.
- **Touch, mouse, keyboard, rotation and size** are Zygone's: see its
  [Touch, mouse and keyboard](https://github.com/ravindu644/zygone/blob/main/docs/INPUT.md).

> [!WARNING]
> While the desktop is shown, its volume is the phone's, and 100 % is as loud as the phone goes. Turn it down before the
> first sound.

## The images

| Image | Desktop |
|---|---|
| `Debian-13-XFCE`, `Kali-Linux-XFCE`, `Ubuntu-24.04-XFCE` | XFCE |
| `Arch-bspwm-Kernel-5.10-and-up`, `Ubuntu-24.04-bspwm` | [bspwm](BSPWM.md) |

Debian XFCE and Arch bspwm ran on a phone in December 2026. The other three are built from the same parts and
were not tried on one yet. If you run one,
[say how it went](https://github.com/Droidspaces/Droidspaces-rootfs-builder/issues).

## The service

`zygone-desktop` runs the desktop, on every image: Xwayland on Zygone's screen, PulseAudio, and XFCE or bspwm on them.
It is Zygone's own [script](https://github.com/ravindu644/zygone/blob/main/docs/desktops/zygone-desktop), and starts
with the container.

A logout gives the phone back to Android, and the desktop stays down until you start it again. In the app's
**Terminal**, as root:

```sh
systemctl restart zygone-desktop
```

When it does not come up, `journalctl -u zygone-desktop` says why, and Zygone's
[Troubleshooting](https://github.com/ravindu644/zygone/blob/main/docs/TROUBLESHOOTING.md#the-screen) has the usual
causes.

## Environment variables

Droidspaces writes the container's **Environment variables** from the app into `/run/droidspaces.env` at every
start. Two of them are for the desktop:

| Variable | What it does |
|---|---|
| `DESKTOP_USER=alice` | [Who the desktop runs as](USERS.md#boot-the-desktop-as-that-user) |
| `DESKTOP_GPU=virgl` | [What draws it](GPU.md): `virgl`, `turnip`, `mali` or `cpu` |

The desktop reads no other. The app's **Terminal** and SSH get all of them, in a login shell.

To try a variable on one program, load the file in a terminal in the desktop and start the program there:

```sh
. /run/droidspaces.env
glxgears -info
```

## An image from before January 2027

It has a service for each desktop, `zygone-xfce` or `zygone-bspwm`, and does not know `DESKTOP_GPU`. To get it without a new
image, as root in the container, with `-x bspwm-session` in place of `-x startxfce4` on bspwm:

```sh
cd /etc/systemd/system && systemctl disable zygone-*.path zygone-*.service
rm -r /etc/systemd/system/zygone-* /usr/local/bin/zygone-user
D=https://raw.githubusercontent.com/ravindu644/zygone/main/docs/desktops
curl -fL -o /usr/local/bin/zygone-desktop $D/zygone-desktop && chmod 755 /usr/local/bin/zygone-desktop
curl -fL -o /etc/systemd/system/zygone-desktop.service $D/zygone-desktop.service
sed -i 's|COMMAND|-x startxfce4|' /etc/systemd/system/zygone-desktop.service
systemctl enable zygone-desktop
```

Then restart the container.

---

Previous: [Users](USERS.md) | Next: [GPU](GPU.md)
