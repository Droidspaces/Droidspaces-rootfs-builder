# VirGL

OpenGL on the phone's GPU, whichever it has. A program hands its OpenGL to Zygone, and Zygone draws it with
the phone's own driver. The server is part of Zygone, the driver for it is in the image, and the container
needs no **GPU access**.

## Turn it on

It takes one drop-in, [virgl.conf](https://github.com/ravindu644/zygone/blob/main/docs/gpu/virgl/virgl.conf), for the desktop's
service. In the container, as root, run the lines for your desktop:

```sh
# XFCE
curl -fL --create-dirs -o /etc/systemd/system/zygone-xfce.service.d/virgl.conf https://raw.githubusercontent.com/ravindu644/zygone/main/docs/gpu/virgl/virgl.conf
systemctl daemon-reload && systemctl restart zygone-xfce

# bspwm
curl -fL --create-dirs -o /etc/systemd/system/zygone-bspwm.service.d/virgl.conf https://raw.githubusercontent.com/ravindu644/zygone/main/docs/gpu/virgl/virgl.conf
systemctl daemon-reload && systemctl restart zygone-bspwm
```

## Test

In a terminal in the desktop:

```sh
glxgears -info
```

It says `GL_RENDERER = virgl (` and your GPU's name. `glxinfo -B` ends with an X error on this driver, so it
is no test.

## Good to know

- **It is for 3D.** Every finished picture is copied back into the container, so heavy scenes gain and simple
  ones can be faster on the CPU. On a Galaxy A16, `refract` in `glmark2` went from 8 to 49 fps.
- **It is OpenGL 2.1, and OpenGL ES 3.1 or 3.2.** There is no Vulkan.
- **Not together with `LIBGL_ALWAYS_SOFTWARE=1`,** which asks for the CPU.
- **`lost connection to rendering server`** ends a program when Zygone's server is gone. Start the program
  again.
- **16 programs at a time.** The next one waits until one ends.

Zygone's [VirGL page](https://github.com/ravindu644/zygone/blob/main/docs/gpu/virgl/README.md) has the
measurements.

---

Back to [GPU](../GPU.md)
