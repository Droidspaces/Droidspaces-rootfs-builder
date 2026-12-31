# Adding an image

An image is one Dockerfile in `templates/`. This page builds one on your computer, then adds a new one.

## Build one

It needs Docker with buildx, `jq` and `xz`:

```sh
./build.sh -a aarch64 -i Debian-13-Minimal
```

- **`-a`** is a folder in `templates/`, and a key in [archs.json](../archs.json).
- **`-i`** is the Dockerfile's name in it, without `.Dockerfile`.
- **`-v`** is optional: the last part of the file's name, `dev` without it.

The result is `Debian-13-Minimal-Droidspaces-rootfs-aarch64-DATE-dev.tar.xz` in the repository's root. To try
it, copy it to the phone and choose **Install from file** in the app.

On a computer that cannot run ARM programs, the script installs QEMU for Docker by itself, with a privileged
container. The build then takes much longer.

## Add a distribution

1. **Copy the nearest template,** such as
   [Debian-13-Minimal](../templates/aarch64/Debian-13-Minimal.Dockerfile), to
   `templates/<arch>/<Name>.Dockerfile`. The name becomes the download's name. Files are copied from the
   repository's root, so `COPY scripts/...` works in all of them.
2. **Change the packages.** Keep [the Android part](#the-android-part).
3. **Describe it.** The last stage has to be called `export`, and carries the labels the app shows:

   ```dockerfile
   FROM scratch AS export
   LABEL droidspaces.name="Debian GNU/Linux 13 (Trixie) - Minimal" \
         droidspaces.distro="Debian" \
         droidspaces.description="Minimal Debian 13 rootfs with basic packages." \
         droidspaces.author="Droidspaces developers"
   COPY --from=customizer / /
   ```

   `name`, `distro` and `description` are required. `author` is "Droidspaces developers" when you leave it
   out. Any other `droidspaces.KEY` label goes into [rootfs.json](RELEASES.md#rootfsjson) as `KEY`.
4. **Check the labels,** which needs no Docker and no network:

   ```sh
   python3 scripts/generate_rootfs_json.py --lint
   ```

5. **Build it and boot it on a phone.** Nothing else has to change: the next [release](RELEASES.md) builds it,
   and the app lists it.

## The Android part

A plain distribution needs a few changes before it runs well on Android, and every template makes them:

- **The network groups:** `aid_inet` (3003), `aid_net_raw` (3004) and `aid_net_admin` (3005), with root in the
  first two. The package manager's own user, such as `_apt`, gets `aid_inet` as its main group.
- **Legacy `iptables`,** because there is no nftables.
- **DHCP on `eth*`,** and the network services skipped in host and none mode.
- **systemd:** the journal in memory and without the kernel's log, the power key ignored, and `udev` kept away
  from the phone's own hardware.
- **OpenRC:** no login prompts on `tty1` to `tty6`, and one on the console.
- **No SSH host keys in the image.** `openssh-server` makes them while the image is built, and everyone would
  get the same ones. The Debian, Kali and Ubuntu templates delete them after the last `apt-get`. On the phone,
  [`ssh-host-keys.service`](../scripts/ssh-host-keys.service) makes new ones, and Kali has a service of its
  own for that. `build.sh` stops when it finds a key in the image.
- **`/etc/droidspaces`,** written last. The app applies general fixes of its own to a rootfs without that
  file, and leaves one that has it alone. So write it only when the template does all of the above.

## The scripts for desktop images

| Script | What it does in the image |
|---|---|
| [`install-zygone`](../scripts/install-zygone) | Fetches Zygone's units, its `zygone-user` helper and the sound file, and enables the desktop. `xfce` or `bspwm` says which. `cheip` takes the sound file alone. |
| [`install-mesa`](../scripts/install-mesa) | Installs lfdevs' newest Mesa and puts it on hold. For Ubuntu 24.04, Debian 13, Kali and Arch, on `aarch64` only. |
| [`build-cheip`](../scripts/cheip/build-cheip) | Builds [Cheip OS](CHEIP.md#for-developers) in a stage of its own, so that no compiler lands in the image. |

`install-zygone` takes every file from one Zygone commit, `ZYGONE_COMMIT` at its top. To follow a newer
Zygone, change that one line. Zygone has no units for bspwm, so the script rewrites the XFCE ones, and stops
the build when they no longer fit.

## Add an architecture

Add a key to [archs.json](../archs.json), with Docker's platform and the GitHub runner that builds it, and
make a folder of the same name in `templates/`. `x86_64` and `x86` are there already, without an image. The
app knows those two, `aarch64` and `armhf`, and shows nothing for any other.

---

Previous: [Cheip OS](CHEIP.md) | Next: [Releases](RELEASES.md)
