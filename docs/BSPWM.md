# The bspwm desktop

A tiling desktop made for fingers: windows share the screen by themselves, and everything has a button, so no
keyboard is needed. It is in `Arch-bspwm-Kernel-5.10-and-up` and `Ubuntu-24.04-bspwm`.
[Turn it on](DESKTOPS.md#turn-it-on) first.

## The top bar

From left to right:

- **The distribution's logo** opens the app list.
- **The dots** are the desktops. Tap one to go there. There is always an empty one at the end.
- **The clock** opens the calendar.
- **The volume** opens the mixer.
- **The battery** is the phone's.
- **The gear** opens the [settings](#settings).
- **The power button** has **Power off** and **Restart** for the container. They ask no password from root, or
  from a user who may use [`sudo`](USERS.md#sudo).

## The dock

- **Left:** the apps, a terminal, the files, and the list of open windows.
- **Middle:** swap the window with the one before or after it, shrink or grow it, rotate the layout, even out
  the sizes, switch between tiled and one window at a time, float, fullscreen, and send it to the next
  desktop.
- **Right:** close the window.

## With a finger

- **Drag the gap between two windows** to resize them.
- **Drag the top edge of a floating window** to move it.
- **Tap a window** to focus it.

## Settings

| Section | What is in it |
|---|---|
| **Appearance** | UI scale, wallpaper, accent colour, gaps, borders, bar style, animations, shadows, font, icons, cursor |
| **Windows** | Focus by tap or hover, the tiling scheme and split |
| **Audio** | The mixer |
| **Bars** | Show or hide the top bar and the dock |
| **System** | Screenshot, task manager, package update, notifications, the compositor, the config files, the reset |
| **Autostart** | Your own scripts, started with the desktop. Tap one to turn it on or off |
| **Power** | The same menu as the power button |

- **The wallpaper list** shows every picture under `~/Pictures`.
- **Update packages** needs [`sudo`](USERS.md#sudo) when the desktop does not run as root.
- **The choices are saved** in `~/.config/bspwm/settings.conf`. Two have no menu entry: `DESKTOPS=3` keeps at
  least three desktops, and `DOCK=compact` makes a shorter dock. Write them into that file, then tap
  **System**, **Restart bspwm**.

## Restore it

**System**, **Reset all settings** forgets your choices. When a config file itself is broken, copy the
desktop's files again. As the desktop's user:

```sh
cp -a /etc/skel/.config /etc/skel/.local /etc/skel/.themes /etc/skel/Pictures ~/
```

This overwrites your changes to those files and leaves everything else alone. Then restart the container.

## For developers

The desktop lives in [`scripts/bspwm/bspwm-theme`](../scripts/bspwm/bspwm-theme). `payload/` is copied as it
is into `/root` and `/etc/skel` when the image is built, and an untouched copy stays at
`/usr/share/droidspaces/bspwm-theme`. [`bspwm-session`](../scripts/bspwm/bspwm-session) starts it.
[`build-rofi`](../scripts/bspwm/build-rofi) builds the Rofi that draws the menus with round corners.

---

Previous: [GPU](GPU.md) | Next: [Adding an image](BUILDING.md)
