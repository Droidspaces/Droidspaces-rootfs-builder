# Users

Every image starts out as root. This page gives you a user of your own, `sudo`, and a desktop that runs as
that user. `alice` stands for the name you pick.

Everything here is typed in the container, as root. It holds for every image but OpenWrt, which has root only.

## Create a user

```sh
useradd -m -s /bin/bash -G aid_inet,aid_net_raw,input,video,tty alice
passwd alice
```

- **`aid_inet` and `aid_net_raw`** are Android's network groups. Without them the user has no network on many
  kernels up to 4.14.
- **`input`, `video` and `tty`** let the user open the phone's hardware when the container has access to it.
- **`-m`** makes the home folder. On a bspwm image it comes with the desktop's theme.

On Kali, `-s /bin/zsh` gives the user Kali's own shell.

On Debian, Ubuntu and Kali XFCE, `adduser alice` does the same in one step: the images tell it to add these
groups.

A user who is there already gets the groups with:

```sh
usermod -aG aid_inet,aid_net_raw,input,video,tty alice
```

## sudo

On Debian, Ubuntu, Kali and Azure Linux:

```sh
usermod -aG sudo alice
```

On Arch and Alpine, where no group may use `sudo` yet:

```sh
usermod -aG wheel alice
echo '%wheel ALL=(ALL:ALL) ALL' > /etc/sudoers.d/09-wheel
chmod 440 /etc/sudoers.d/09-wheel
```

Keep the `09`. The Arch bspwm image has a `10-droidspaces-power` beside it, which lets the desktop's **Power
off** work without a password, and with `sudo` the last file wins.

## Boot the desktop as that user

XFCE and bspwm both run as root until you name someone else. Cheip OS has a user already, and yours needs
[one more group](CHEIP.md#its-user) there.

1. **Create the user,** as [above](#create-a-user). For [Turnip](gpu/TURNIP.md) or [Mali](gpu/MALI.md) it
   needs one more group, which is there once the container has **GPU access**:

   ```sh
   usermod -aG droidspaces-gpu alice
   ```

2. **Name the user.** In the app, open the container's menu, **Edit configuration**, and under **Advanced
   options** tap **Environment variables**. Add this line, then **Save changes**:

   ```
   DESKTOP_USER=alice
   ```

3. **Restart the container.** The desktop comes up as `alice`.

The desktop, its sound server and Xwayland now all run as that user, with the user's own home and settings.
Programs that root starts cannot open a window there any more: Xwayland lets in only the user it runs as.

Take the line out and restart to go back to root.

**The desktop does not come up any more?** `journalctl -t zygone-user` says
`DESKTOP_USER names no user of this container` when the name has a typo or the user was never created.

---

Previous: [Images](IMAGES.md) | Next: [Desktop images](DESKTOPS.md)
