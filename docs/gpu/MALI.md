# Mali, natively

OpenGL on the Mali itself, with Panfrost on the phone's own kernel driver. Advanced: the Mesa is an
experimental fork, and XFCE on a Mali-G76 is what it was seen on. If it does not work on your phone,
[VirGL](VIRGL.md) draws on a Mali too.

## Turn it on

1. **Give the container the GPU.** In the app, open the container's menu, **Edit configuration**, turn on
   **GPU access**, **Save changes**, and restart the container. In it, `ls /dev/mali0` now finds the GPU.
2. **Let your user in,** if the desktop [does not run as root](../USERS.md#boot-the-desktop-as-that-user). As
   root:

   ```sh
   usermod -aG droidspaces-gpu alice
   ```

3. **Get the Mesa.** Sign in to GitHub, open the newest run of
   [Panfrost on kbase](https://github.com/ravindu644/tensor-g1-proot-gpu/actions/workflows/zygone-panfrost-kbase.yml),
   and download `panfrost-kbase-debian-trixie-arm64`. It is built for Debian 13. GitHub deletes it after 30
   days: then, and for another distribution, build it with the commands in
   [the workflow](https://github.com/ravindu644/tensor-g1-proot-gpu/blob/zygone/mediatek-atoms/.github/workflows/zygone-panfrost-kbase.yml).
4. **Install it.** Unzip the download, and in the container, as root, in the folder with the `.tar.gz`:

   ```sh
   tar -xzf panfrost-kbase-*-debian-trixie-arm64.tar.gz -C /
   ```

   Everything lands in `/opt/panfrost-kbase`. The image's own Mesa stays as it is.
5. **Add the settings.** As root, run the lines for your desktop:

   ```sh
   # XFCE
   curl -fL --create-dirs -o /etc/systemd/system/zygone-xfce.service.d/mali.conf https://raw.githubusercontent.com/ravindu644/zygone/main/docs/gpu/mali/mali-xfce.conf
   curl -fL --create-dirs -o /etc/systemd/system/zygone-x.service.d/mali-x.conf https://raw.githubusercontent.com/ravindu644/zygone/main/docs/gpu/mali/mali-x.conf
   systemctl daemon-reload && systemctl restart zygone-xfce

   # bspwm
   curl -fL --create-dirs -o /etc/systemd/system/zygone-bspwm.service.d/mali.conf https://raw.githubusercontent.com/ravindu644/zygone/main/docs/gpu/mali/mali-xfce.conf
   curl -fL --create-dirs -o /etc/systemd/system/zygone-x.service.d/mali-x.conf https://raw.githubusercontent.com/ravindu644/zygone/main/docs/gpu/mali/mali-x.conf
   systemctl daemon-reload && systemctl restart zygone-bspwm
   ```

[mali-xfce.conf](https://github.com/ravindu644/zygone/blob/main/docs/gpu/mali/mali-xfce.conf) points the
desktop's programs at that Mesa, on bspwm too.
[mali-x.conf](https://github.com/ravindu644/zygone/blob/main/docs/gpu/mali/mali-x.conf) keeps Xwayland itself on
the CPU.

## Test

In a terminal in the desktop, `glxinfo -B | grep renderer` names the Mali and `Panfrost`.

## Vulkan, Plasma and the patched kernel

Those take another Mesa, PanVK, and a kernel with a patched Mali driver. Zygone's
[Mali page](https://github.com/ravindu644/zygone/blob/main/docs/gpu/mali/README.md) covers them.

---

Back to [GPU](../GPU.md)
