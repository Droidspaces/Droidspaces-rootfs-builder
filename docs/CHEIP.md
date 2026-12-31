# Cheip OS

[Cheip OS](https://github.com/cheipstudio-cmyk/cheip-os) is a phone interface written in Rust: a lock screen, a
home screen with widgets, quick settings, a keyboard of its own, a browser and a Store with Linux apps. The image
`Alpine-Cheip-OS` runs it in a container, on the phone's own screen. [Turn it on](DESKTOPS.md#turn-it-on) first.

It is the work of [cheipstudio-cmyk](https://github.com/cheipstudio-cmyk), under the GPL 3.0. This image is not one
of its releases, so bring what goes wrong here to
[this repository](https://github.com/Droidspaces/Droidspaces-rootfs-builder/issues), not to them.

> [!NOTE]
> The image was not tried on a phone yet. The interface ran on a computer, on Zygone's own server.

## The first start

- **Set it up.** It asks for the time zone, the date and the time. The clock is the phone's, so leave the last two as
  they are.
- **Move Zygone's edge bar** when it covers a key at the right of the keyboard: hold it for a moment, then drag
  it up.
- **Hold Volume Down** to go back to Android, as on every desktop.

## What works, and what does not

| | |
|---|---|
| Touch, pinch, the volume keys, turning the screen | Yes, through Zygone |
| Sound | Goes to Zygone, like the other desktops' |
| The browser, and the files, notes, clock, calendar and calculator | Yes |
| Linux apps from the Store | Yes, from Alpine's packages. Komikku and Solanum are not in Alpine 3.23, so those two do not install |
| **Power off** and **Restart** | They end or restart the container. The phone stays on |
| **Lock** | Turns the picture black. A touch brings it back |
| Internet | The container's own. The Wi-Fi page finds nothing |
| Bluetooth, calls, messages, the camera, the torch | No, they are Android's |
| Android apps | No. They need Waydroid |
| The brightness, the clock, the battery limit, the CPU settings | No, they are Android's |
| Cheip OS' own updates | Off. A newer image has them |

None of Cheip OS' system services are in the image. They set the phone's CPU, charger, memory and Wi-Fi chip,
which is right on a phone that Cheip OS owns, and wrong next to Android.

## Who draws it

The phone's GPU does, through [VirGL](gpu/VIRGL.md), and the container needs no **GPU access**. The CPU can do it
too, with a renderer of the interface's own that is much lighter than Mesa's llvmpipe. It leaves out the
animations.

Set `cheip_draw` to `virgl` or `cpu` in `/etc/conf.d/zygone-cheip`, then restart it. In the app's **Terminal**:

```sh
sed -i 's/^cheip_draw=.*/cheip_draw=cpu/' /etc/conf.d/zygone-cheip
rc-service zygone-cheip restart
```

The log says which one it is, `renderer GPU` or `renderer CPU`:

```sh
grep renderer /var/log/zygone-cheip.log
```

Programs inside it, such as the browser, always draw with the CPU: every web page would take some of VirGL's 16
programs.

## The service

`zygone-cheip` runs it, with OpenRC. When it does not come up, `/var/log/zygone-cheip.log` says why. After 5
crashes in a minute it stays down, until `rc-service zygone-cheip restart`.

## Its user

It runs as the user `cheip`, not as root, and only a small helper gets root, for the power menu, the time zone and
the Store. The user has no password.

To run it as [a user of your own](USERS.md#boot-the-desktop-as-that-user), put that one into `wheel` too, which may
start the helper:

```sh
usermod -aG wheel alice
```

## For developers

Cheip OS' own packages draw straight on the screen and read the touchscreen themselves. On an Android phone both
are Android's, so the image has the variant that opens a window instead, which its source keeps for work on a
computer. [`build-cheip`](../scripts/cheip/build-cheip) builds it from one commit, with
[`zygone.patch`](../scripts/cheip/zygone.patch) on top: touch and the volume keys come from the window, the
interface fits itself to the screen, and the updates and the brightness stay off. To follow a newer Cheip OS,
change `CHEIP_COMMIT` and make the patch fit.

The compiler needs 9 GB of memory for it. On a computer that cannot run ARM programs it takes very long.

---

Previous: [The bspwm desktop](BSPWM.md) | Next: [Adding an image](BUILDING.md)
