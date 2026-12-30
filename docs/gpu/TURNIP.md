# Turnip

The Adreno itself, with OpenGL and Vulkan. The Mesa it needs,
[lfdevs' build](https://github.com/lfdevs/mesa-for-android-container), is in every desktop image already, so
skip any guide that has you install it.

## Turn it on

1. **Give the container the GPU.** In the app, open the container's menu, **Edit configuration**, turn on
   **GPU access**, **Save changes**, and restart the container. In it, `ls /dev/kgsl-3d0` now finds the GPU.
2. **Let your user in,** if the desktop [does not run as root](../USERS.md#boot-the-desktop-as-that-user). As
   root:

   ```sh
   usermod -aG droidspaces-gpu alice
   ```

3. **Give Xwayland the driver,** with the drop-in
   [turnip-x.conf](https://github.com/ravindu644/zygone/blob/main/docs/gpu/turnip/turnip-x.conf). As root, the
   first lines for both desktops, then the one for yours:

   ```sh
   curl -fL --create-dirs -o /etc/systemd/system/zygone-x.service.d/turnip.conf https://raw.githubusercontent.com/ravindu644/zygone/main/docs/gpu/turnip/turnip-x.conf
   systemctl daemon-reload

   systemctl restart zygone-xfce     # XFCE
   systemctl restart zygone-bspwm    # bspwm
   ```

## Test

In a terminal in the desktop, `glxinfo -B | grep renderer` names `zink` and `Turnip`. On an Adreno 610,
full-screen `glxgears` ran at 84 fps in XFCE, against 50 on the CPU.

## Good to know

- **The file is for Xwayland, not for the desktop.** Its `MESA_LOADER_DRIVER_OVERRIDE=kgsl` in the desktop's
  own service, or in your shell, ends every X11 OpenGL program with `X error: 11`
  ([#142](https://github.com/lfdevs/mesa-for-android-container/issues/142)).
- **OpenGL ES programs that use EGL,** such as `es2gears_x11`, stay on the CPU.
- **An upgrade leaves this Mesa alone.** Its packages are on hold in `apt`, and on `IgnorePkg` in `pacman`. On
  Arch the libraries around it do move on, and one day it may no longer load. Then install the newest build
  from [lfdevs' releases](https://github.com/lfdevs/mesa-for-android-container/releases).

Zygone's [Turnip page](https://github.com/ravindu644/zygone/blob/main/docs/gpu/turnip/README.md) has the
settings for Plasma, and says what each variable does.

---

Back to [GPU](../GPU.md)
