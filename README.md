# Droidspaces RootFS Builder

Builds rootfs tarballs for [Droidspaces](https://github.com/ravindu644/Droidspaces-OSS) from Dockerfiles,
publishes them as GitHub releases, and regenerates `rootfs.json` on every release.

## Layout

```
archs.json                  supported architectures -> docker platform + CI runner
build.sh                    builds one template for one arch
templates/<arch>/<Name>.Dockerfile
scripts/generate_rootfs_json.py
scripts/install-zygone      Zygone's units, helper and sound file for the desktop templates, one pinned commit
rootfs.json                 generated, do not edit by hand
```

## Adding a distro

Create `templates/<arch>/<Name>.Dockerfile`. That is the whole change.

The Dockerfile must end with an `export` stage carrying the metadata labels:

```dockerfile
FROM scratch AS export
LABEL droidspaces.name="Ubuntu 24.04 LTS - Minimal" \
      droidspaces.distro="Ubuntu" \
      droidspaces.description="Minimal Ubuntu 24.04 rootfs with basic packages." \
      droidspaces.author="Droidspaces developers"
COPY --from=customizer / /
```

`name`, `distro`, and `description` are required. `author` defaults to "Droidspaces developers".
Any extra `droidspaces.<key>` label is copied into the `rootfs.json` entry as `<key>`.

Build context is the repo root, so `COPY scripts/...` works from any template.

## Adding an architecture

Add a key to `archs.json` and create `templates/<arch>/`.

## Building locally

```sh
./build.sh -a aarch64 -i Ubuntu-24.04-Minimal
```

Needs docker with buildx, jq, and xz. QEMU is registered automatically when the host
cannot run the target platform natively.

## Checking labels

```sh
python3 scripts/generate_rootfs_json.py --lint
```

## CI

`.github/workflows/build-rootfs-releases.yml` runs on push to `main`, weekly, or by hand.
It lints labels, builds every template in parallel on the runner for its arch, creates one
release with all tarballs, then regenerates and commits `rootfs.json`. The first failed
build cancels the rest and blocks the release. The manual "update_json_only" input regenerates `rootfs.json` from the
current latest release without building.

## Desktop templates

The GUI templates (`*-XFCE`, `*-bspwm`) show their desktop on the phone's screen through
[Zygone](https://github.com/ravindu644/zygone), on Android only. Nothing is set up inside the
container. Install Zygone on the phone and turn on **Zygone display** for the container, as in
[Give the container the screen](https://github.com/ravindu644/zygone/blob/main/docs/DESKTOPS.md#give-the-container-the-screen).
The desktop then starts with the container. With the switch off the container boots with no
desktop.

`scripts/install-zygone` fetches Zygone's own files into the image at build time, from the one
Zygone commit pinned in it:

- **`/usr/local/bin/zygone-user`**, which the units start Xwayland, PulseAudio and the desktop
  with: as root, or as [the desktop user](#the-desktop-user).
- **The units** from [Zygone's XFCE page](https://github.com/ravindu644/zygone/blob/main/docs/desktops/xfce/README.md):
  `zygone-x.service` runs Xwayland on Zygone's screen, `zygone-xfce.service` runs XFCE on it, and
  `zygone-xfce.path` starts them when Zygone's socket appears. Zygone has no bspwm units, so the
  bspwm templates get the same three with `zygone-bspwm` in the names, starting
  `scripts/bspwm/bspwm-session`.
- **Sound:** `/etc/pulse/default.pa.d/zygone.pa` plays PulseAudio into Zygone's speaker pipe. See
  [Sound](https://github.com/ravindu644/zygone/blob/main/docs/SOUND.md).

The CPU draws the desktop (llvmpipe). `scripts/install-mesa` puts lfdevs' Mesa into the image, so
an Adreno needs only GPU access and a drop-in from Zygone's
[GPU](https://github.com/ravindu644/zygone/blob/main/docs/GPU.md) page, which also has
VirGL and Mali. In a bspwm image, a drop-in written for `zygone-xfce.service` goes into
`zygone-bspwm.service.d`.

### The desktop user

The desktop runs as root unless `DESKTOP_USER` names a user of the container. XFCE and bspwm
templates read the same variable. Add `DESKTOP_USER=alice` to the container's Environment
variables in the app and restart the container. Zygone's
[A desktop that is not root](https://github.com/ravindu644/zygone/blob/main/docs/DESKTOPS.md#a-desktop-that-is-not-root)
has the steps and how it works.

Create the user first, **inside the container**, as root.

Debian / Ubuntu / Kali - use `adduser`, which adds the Android network groups the templates set
in `adduser.conf`. Plain `useradd` skips them and leaves the user with no network:

```sh
adduser alice                     # home, groups and password in one step
usermod -aG sudo alice            # optional: sudo
```

Arch - `useradd` creates nothing by default, so pass all of it:

```sh
useradd -m -G wheel,aid_inet,aid_net_raw,input,video,tty alice
passwd alice
```

`-m` creates the home, `aid_inet,aid_net_raw` give network access on Android kernels, and
`input,video,tty` give hardware access. Skipping `-G` leaves the user with no network.

Optional, for `sudo pacman -Syu` from Settings > Update packages (Power off and Restart
already work without it):

```sh
echo '%wheel ALL=(ALL:ALL) ALL' > /etc/sudoers.d/11-wheel && chmod 440 /etc/sudoers.d/11-wheel
```

In a bspwm image the new home gets the theme from `/etc/skel`.

The bspwm templates (`Ubuntu-24.04-bspwm`, `Arch-bspwm-Kernel-5.10-and-up`) are XFCE's package
set with the desktop swapped for the bspwm tiling WM plus a touch-friendly Catppuccin theme
(polybar bar + dock, rofi menus, PulseAudio Volume Control, dynamic desktops, drag-to-resize,
a settings hub). The theme lives in `scripts/bspwm/bspwm-theme/`. It is kept as a read-only
master at `/usr/share/droidspaces/bspwm-theme` and copied at build time into `/root` and
`/etc/skel`. The same `scripts/bspwm/bspwm-theme` payload is published as a standalone importer
for raw bspwm installs.

The theme itself is init- and distro-agnostic: it picks `pacman` or `apt`, reads the top-bar
logo from `os-release`, bundles its own fonts, and uses `poweroff`/`reboot` where there is no
`systemctl`. The templates start it from `zygone-bspwm.service`.
