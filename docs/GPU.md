# GPU

The desktop images draw with the CPU at first. That is fine for the desktop itself and slow for 3D. This page
finds the right way to your phone's GPU.

## Which GPU the phone has

In a root shell on the phone, not in the container:

```sh
ls /dev | grep -E 'kgsl|mali|pvr'
```

`kgsl-3d0` is an Adreno, `mali0` a Mali, `pvrsrvkm` a PowerVR.

## Turn it on

| In the app | For | What it is |
|---|---|---|
| `DESKTOP_GPU=virgl` | Any GPU | [VirGL](gpu/VIRGL.md): OpenGL through Zygone. No GPU access needed. Seen on Mali and Adreno. Start here. |
| `DESKTOP_GPU=turnip` | Adreno | [Turnip](gpu/TURNIP.md): the GPU itself, with OpenGL and Vulkan. |
| `DESKTOP_GPU=mali` | Mali | [Mali, natively](gpu/MALI.md): the GPU itself, with a Mesa you install. Advanced. |
| `DESKTOP_GPU=cpu` | Any phone | The CPU, also when Mesa finds a GPU by itself. |

1. **Add the line.** In the app, open the container's menu, **Edit configuration**, and under **Advanced options** tap
   **Environment variables**. Add one line from the table, then **Save changes**.
2. **Restart the container.** The desktop, and every program you start in it, now draws that way.

Take the line out and restart to go back.

**When it cannot be used,** because of a typo, a missing driver, or a GPU that the desktop's user may not open, the CPU
draws, and `journalctl -t zygone-desktop` says why.

An image from before January 2027 does not know the line yet:
[this](DESKTOPS.md#an-image-from-before-january-2027) adds it.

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
