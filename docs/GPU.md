# GPU

The XFCE and bspwm images draw with the CPU at first. That is fine for the desktop itself and slow for 3D. This page
finds the right way to your phone's GPU.

Cheip OS draws with VirGL from the start, and has [a setting of its own](CHEIP.md#who-draws-it).

## Which GPU the phone has

In a root shell on the phone, not in the container:

```sh
ls /dev | grep -E 'kgsl|mali|pvr'
```

`kgsl-3d0` is an Adreno, `mali0` a Mali, `pvrsrvkm` a PowerVR.

## Pick a path

| GPU | Path |
|---|---|
| Any | [VirGL](gpu/VIRGL.md): OpenGL through Zygone. One file, no GPU access needed. Seen on Mali and Adreno. Start here. |
| Adreno | [Turnip](gpu/TURNIP.md): the GPU itself, with OpenGL and Vulkan. |
| Mali | [Mali, natively](gpu/MALI.md): the GPU itself, with a Mesa you install. Advanced. |

Use one at a time.

## Where the settings go

A GPU path is a few environment variables. The desktop is a systemd service, so they go into a drop-in: a
small `.conf` file in a folder named after the service. The files come from
[Zygone's docs](https://github.com/ravindu644/zygone/tree/main/docs/gpu), and each page here has the command
for each desktop.

| Desktop | Its programs | Xwayland |
|---|---|---|
| XFCE | `/etc/systemd/system/zygone-xfce.service.d/` | `/etc/systemd/system/zygone-x.service.d/` |
| bspwm | `/etc/systemd/system/zygone-bspwm.service.d/` | `/etc/systemd/system/zygone-x.service.d/` |

A command from Zygone's own pages that names `zygone-xfce` works on a bspwm image once you write
`zygone-bspwm` in its place. The bspwm commands on these pages are made that way, and were not run on a phone
yet.

The app's **Environment variables** do not reach the desktop:
[Environment variables](DESKTOPS.md#environment-variables) says what they do reach.

**To go back to the CPU,** delete the `.conf` file, run `systemctl daemon-reload` and restart the desktop's
service.

## Who draws now

In a terminal in the desktop:

```sh
glxinfo -B | grep renderer
```

| The renderer reads | Who draws |
|---|---|
| `llvmpipe (LLVM ...)` | The CPU |
| `zink Vulkan ... (Turnip Adreno ...)` | The Adreno, through [Turnip](gpu/TURNIP.md) |
| A name with `Panfrost` in it | The [Mali itself](gpu/MALI.md) |

On VirGL `glxinfo` ends with an X error. `glxgears -info` names the renderer there: `virgl (` and the GPU's
name.

---

Previous: [Desktop images](DESKTOPS.md) | Next: [The bspwm desktop](BSPWM.md)
