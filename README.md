[![Latest release](https://img.shields.io/github/v/release/Droidspaces/Droidspaces-rootfs-builder?label=Release&style=for-the-badge)](https://github.com/Droidspaces/Droidspaces-rootfs-builder/releases/latest)

# Droidspaces RootFS Builder

The Linux images behind the **Repository** button in
[Droidspaces](https://github.com/ravindu644/Droidspaces-OSS): Alpine, Arch, Azure Linux, Debian, Kali, OpenWrt
and Ubuntu, already fixed up for Android's kernels. Each one is a Dockerfile in this repository, and GitHub
Actions builds and publishes them all, every week.

- **They boot on a phone as they are.** Networking, `iptables`, `udev` and the logs are set up for Android, so
  there is nothing to repair after the install.
- **A desktop on the phone's own screen.** The XFCE, bspwm and Cheip OS images come up on
  [Zygone](https://github.com/ravindu644/zygone) with sound, once its switch is on.
- **The GPU, when you want it.** [VirGL](docs/gpu/VIRGL.md) for a Mali or an Adreno, and
  [Turnip](docs/gpu/TURNIP.md) for an Adreno, are one small file each. The Mesa they need is in the desktop
  images.
- **From tiny to complete.** Minimal is a small system with SSH, Base adds compilers and Docker, and the
  desktop images add the screen.
- **One file per image.** A new distribution is one Dockerfile. The build, the release and the app's list pick
  it up by themselves.

## Get started

To use an image:

1. In the Droidspaces app, open **Containers**, tap **+**, then **Repository**.
2. Pick an image, tap **Download**, then **Install**. [Images](docs/IMAGES.md) says which one is which.
3. For a desktop, turn on **Zygone display** first: [Desktop images](docs/DESKTOPS.md).

To build one, with Docker, `jq` and `xz` installed:

```sh
./build.sh -a aarch64 -i Debian-13-Minimal
```

[Adding an image](docs/BUILDING.md) goes from there to a new distribution.

## The desktop user

XFCE and bspwm run as root until you name another user. In short: create the user in the container, add
`DESKTOP_USER=alice` to the container's **Environment variables** in the app, and restart the container.
[Users](docs/USERS.md#boot-the-desktop-as-that-user) has each step.

> [!WARNING]
> The OpenWrt image has no root password. Set one with `passwd` before a hotspot or a USB cable shares its network, or
> everyone on it can open the router's settings.

## Documentation

| Page | What it covers |
|------|----------------|
| [Images](docs/IMAGES.md) | Which images there are, how to get one, and the first steps inside: passwords, SSH, OpenWrt. |
| [Users](docs/USERS.md) | A user of your own, `sudo`, and booting the desktop as that user. |
| [Desktop images](docs/DESKTOPS.md) | XFCE, bspwm and Cheip OS on the phone's screen, their services, and what the app's environment variables reach. |
| [GPU](docs/GPU.md) | Who draws the desktop, and the way to the phone's GPU: VirGL, Turnip or Mali. |
| [The bspwm desktop](docs/BSPWM.md) | The touch desktop's bars, gestures and settings, and how to restore it. |
| [Cheip OS](docs/CHEIP.md) | The phone interface on Alpine: what works in a container, who draws it, its service and user. |
| [Adding an image](docs/BUILDING.md) | Building on your computer, a new distribution, its labels, a new architecture. |
| [Releases](docs/RELEASES.md) | What GitHub Actions does on a push and every week, `rootfs.json`, and the cleanup. |

## Credits

- [Cheip OS](https://github.com/cheipstudio-cmyk/cheip-os) by cheipstudio-cmyk, the phone interface of the Alpine
  image, under the GPL 3.0 and built here with [a patch](scripts/cheip/zygone.patch).
- [mesa-for-android-container](https://github.com/lfdevs/mesa-for-android-container) by lfdevs, the Mesa in
  the desktop images.
- [Catppuccin](https://github.com/catppuccin/catppuccin), whose Mocha colors and GTK theme the bspwm desktop
  wears.
- [Inter](https://github.com/rsms/inter), the bspwm desktop's font, under the
  [SIL Open Font License](scripts/bspwm/bspwm-theme/fonts/Inter-LICENSE.txt).
- [Nerd Fonts](https://github.com/ryanoasis/nerd-fonts), whose symbols are the icons on its bars.
- [Rofi](https://github.com/davatorium/rofi), its menus, built here with [one fix](scripts/bspwm/build-rofi)
  for their round corners.
