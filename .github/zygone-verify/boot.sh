#!/bin/bash
# boot.sh ROOT xfce|bspwm OUT: boots the image in systemd-nspawn with a headless weston standing in
# for Zygone's socket, once as root and once with DESKTOP_USER=alice, and checks that the desktop
# comes up on it. Not a phone: it shows that the image carries all the units need, nothing more.
set -u
R=$(realpath "$1") D=$2 OUT=$3
mkdir -p "$OUT"; OUT=$(realpath "$OUT")
fail=0
ok()  { echo "ok    $*"; }
bad() { echo "FAIL  $*"; fail=1; }
CT_PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin

sudo apt-get update -qq
sudo apt-get install -y -qq systemd-container weston >/dev/null

# Zygone's folder: a Wayland socket and a speaker pipe.
Z=/tmp/zygone
mkdir -p -m 700 "$Z"
weston_up() {
    for shell in --shell=kiosk --shell=kiosk-shell.so ""; do
        # shellcheck disable=SC2086
        XDG_RUNTIME_DIR=$Z weston --backend=headless --socket=wayland-0 --width=1080 --height=2340 \
            $shell >"$OUT/weston.log" 2>&1 &
        wpid=$!
        for _ in $(seq 50); do [ -S "$Z/wayland-0" ] && return 0; sleep 0.1; done
        kill "$wpid" 2>/dev/null
    done
    return 1
}
weston_up || { cat "$OUT/weston.log"; echo "FAIL  no stand-in compositor, nothing was tested"; exit 1; }
mkfifo "$Z/speaker"
chmod 755 "$Z"; chmod 666 "$Z/wayland-0" "$Z/speaker"

L=
in_ct() { sudo nsenter -t "$L" -m -u -i -n -p -r -w -- /usr/bin/env -i PATH=$CT_PATH "$@"; }

boot() { # boot ROUND [ENVFILE]
    sudo systemd-nspawn -q -D "$R" -M zt --boot --private-network --bind="$Z:/run/zygone" \
        ${2:+--bind-ro="$2:/run/droidspaces.env"} >"$OUT/console-$1.log" 2>&1 &
    L=
    for _ in $(seq 60); do
        L=$(machinectl show zt -p Leader --value 2>/dev/null)
        [ -n "$L" ] && [ "$L" != 0 ] && return 0
        sleep 1
    done
    tail -30 "$OUT/console-$1.log"
    return 1
}

halt() {
    in_ct systemctl poweroff >/dev/null 2>&1
    for _ in $(seq 90); do machinectl show zt >/dev/null 2>&1 || return 0; sleep 1; done
    sudo machinectl terminate zt; sleep 3
}

check() { # check USER
    u=$1
    for _ in $(seq 120); do
        in_ct systemctl is-active -q zygone-x.service "zygone-$D.service" && break
        sleep 1
    done
    in_ct systemctl is-active -q zygone-x.service "zygone-$D.service" \
        && ok "[$u] zygone-x and zygone-$D are active" || bad "[$u] the units are not active"
    sleep 25    # the session draws

    uid=$(in_ct id -u "$u"); gid=$(in_ct id -g "$u")
    home=$(in_ct getent passwd "$u" | cut -d: -f6)
    as_u() { in_ct setpriv --reuid "$uid" --regid "$gid" --init-groups /usr/bin/env -i PATH=$CT_PATH \
        HOME="$home" USER="$u" XDG_RUNTIME_DIR="/run/user/$uid" DISPLAY=:1 "$@"; }

    echo "--- [$u] processes"
    in_ct ps -eo user:16,args | grep -E '[X]wayland|[p]ulseaudio|[x]fce4-session|[x]fwm4|[x]fce4-panel|[b]spwm|[p]olybar|[s]xhkd' | cut -c1-160
    [ "$D" = xfce ] && session=xfce4-session || session=bspwm
    for p in Xwayland pulseaudio "$session"; do
        owner=$(in_ct ps -o user= -C "$p" | sort -u | tr -d ' ' | tr '\n' ' ')
        [ "$owner" = "$u " ] && ok "[$u] $p runs as $u" || bad "[$u] $p runs as '${owner}'"
    done

    echo "--- [$u] the X display"
    as_u xdpyinfo | grep -E 'vendor string|dimensions' || bad "[$u] xdpyinfo cannot reach :1"
    as_u glxinfo -B 2>&1 | grep -iE 'renderer string|direct rendering|error' | head -5
    sink=$(as_u pactl info 2>&1 | sed -n 's/^Default Sink: //p')
    [ "$sink" = phone ] && ok "[$u] PulseAudio's default sink is the phone" || bad "[$u] default sink is '${sink}'"

    as_u sh -c 'scrot -o /var/tmp/shot.png || xfce4-screenshooter -f -s /var/tmp/shot.png || import -window root /var/tmp/shot.png' \
        >/dev/null 2>&1
    sudo cp "$R/var/tmp/shot.png" "$OUT/shot-$u.png" 2>/dev/null && sudo chmod 644 "$OUT/shot-$u.png" \
        || echo "note  [$u] no screenshot"
    sudo rm -f "$R/var/tmp/shot.png"

    echo "--- [$u] journal"
    in_ct journalctl -b --no-pager -o cat -u zygone-x -u "zygone-$D" -t zygone-user 2>&1 | tail -60 | tee "$OUT/journal-$u.log" | cut -c1-200
    echo "--- [$u] failed units"
    in_ct systemctl --failed --no-legend --no-pager
}

echo "=== as root, the default"
if boot root; then
    check root

    echo "=== a desktop user, made the way the README says"
    if in_ct sh -c 'command -v adduser >/dev/null'; then
        in_ct adduser --disabled-password --gecos "" alice >/dev/null
    else
        in_ct useradd -m -G wheel,aid_inet,aid_net_raw,input,video,tty alice
    fi
    groups=$(in_ct id -nG alice); echo "alice: $groups"
    for g in aid_inet aid_net_raw; do
        case " $groups " in
            *" $g "*) ok "alice is in $g" ;;
            *) bad "alice is not in $g" ;;
        esac
    done
    if [ "$D" = bspwm ]; then
        in_ct test -x /home/alice/.config/bspwm/bspwmrc && ok "alice's home has the theme from /etc/skel" \
            || bad "alice's home has no bspwm theme"
    fi
    halt
else
    bad "the container did not boot"
fi

echo DESKTOP_USER=alice >/tmp/droidspaces.env
if boot alice /tmp/droidspaces.env; then
    check alice
    halt
else
    bad "the container did not boot a second time"
fi

kill "$wpid" 2>/dev/null
exit $fail
