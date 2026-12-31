# Images

Every image here is a complete root filesystem for
[Droidspaces](https://github.com/ravindu644/Droidspaces-OSS). This page helps you pick one, get it, and do the
first things inside.

## Which one

| Distribution | Minimal | Base | XFCE | bspwm | Cheip OS |
|---|---|---|---|---|---|
| Alpine 3.23 | yes | yes | | | yes |
| Arch Linux, kernel 5.10 or newer | yes | yes | | yes | |
| Azure Linux 3.0 | yes | | | | |
| Debian 13 | yes | yes | yes | | |
| Kali Linux | yes | | yes | | |
| [OpenWrt 24.10](#openwrt) | yes | | | | |
| Ubuntu 22.04 | yes | yes | | | |
| Ubuntu 24.04 | yes | yes | yes | yes | |

- **Minimal:** a small system with network tools, `sudo` and an SSH server.
- **Base:** compilers, Python and Docker as well. Docker starts with the container, except on Arch:
  `systemctl enable --now docker`.
- **XFCE:** what Base has, plus the XFCE desktop and Firefox.
- **bspwm:** a touch desktop with tiled windows, without the compilers and Docker. See
  [The bspwm desktop](BSPWM.md).
- **Cheip OS:** a phone interface, with a lock screen, a home screen and its own keyboard. See
  [Cheip OS](CHEIP.md).

All of them are for 64-bit ARM (`aarch64`). OpenWrt is there for 32-bit ARM (`armhf`) too. The app shows only
what fits the phone.

## Get one

**In the app:** **Containers**, **+**, **Repository**, then **Download** and **Install** on the image's card.
The
[installation guide](https://github.com/ravindu644/Droidspaces-OSS/blob/main/Documentation/Installation-Android.md#step-2-install-a-container)
covers the wizard that follows.

**By hand:** take the `.tar.xz` from the
[latest release](https://github.com/Droidspaces/Droidspaces-rootfs-builder/releases/latest), and in the app
choose **Install from file**. Its checksum is the `sha256` of its entry in [rootfs.json](../rootfs.json). Link
to that page, not to a file on it: old releases are [deleted](RELEASES.md#the-cleanup).

**On a Linux host:** the same files work, without the desktop. See
[Linux installation](https://github.com/ravindu644/Droidspaces-OSS/blob/main/Documentation/Installation-Linux.md).

## What is set up for Android

- **Network groups.** Many Android kernels up to 4.14 give a program no network unless it is in the groups
  `aid_inet` and `aid_net_raw`. Root and the package manager are in them. [Your own user](USERS.md) has to be
  too.
- **`iptables` is the legacy one,** because Android's kernels have no nftables.
- **DHCP runs only when the container has a network of its own.** In host and none mode the network services
  stay off, so they never touch the phone's connection.
- **The power key does nothing in the container.** It would shut it down otherwise.
- **Logs are kept in memory,** up to 200 MB, on the images with systemd. They are gone after a restart.

## First steps

**Root's password is locked.** The app's **Terminal** does not ask for one. The login prompt on **Console**
does: set one with `passwd` first. OpenWrt is [the exception](#openwrt).

**SSH** refuses root, so [create a user](USERS.md) for it. The server runs from the start on Alpine, Azure
Linux, Debian and Ubuntu. On the others, as root:

```sh
systemctl enable --now sshd   # Arch
systemctl enable --now ssh    # Kali
```

Every install makes its own SSH host keys at its first start.

> [!IMPORTANT]
> The Debian, Kali and Ubuntu images of release `v20261230-190331` and older do not. They came with keys from the build,
> which anyone can download. A container you installed from one still has them when this prints something, as root:
>
> ```sh
> grep -l buildkitsandbox /etc/ssh/ssh_host_*.pub
> ```
>
> Give it keys of its own, then restart it. Computers that know the container will warn that its key changed.
>
> ```sh
> rm /etc/ssh/ssh_host_* && ssh-keygen -A
> ```

## OpenWrt

A router, not a desktop or a server. It comes with a DHCP and DNS server and the LuCI web interface, and is
set up for three jobs:

| It routes for | Interface | Its address there |
|---|---|---|
| Containers in Droidspaces' [gateway mode](https://github.com/ravindu644/Droidspaces-OSS/blob/main/Documentation/Features.md#gateway-container-and-gateway-lan) | `eth1` | `192.168.41.1` |
| A computer on the USB cable, with USB Arsenal's gateway mode | `usb0` | `192.168.43.1` |
| The hotspot of [VirtualAP](https://github.com/ravindu644/VirtualAP)'s container mode | `vaplan0` | set by VirtualAP |

Its own internet comes in on `eth0`, so run it in NAT mode.

> [!WARNING]
> Root has no password at all, and LuCI is open to the hotspot, the USB cable and the phone itself. Run `passwd` in the
> container before you share its network.

---

Next: [Users](USERS.md)
