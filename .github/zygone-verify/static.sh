#!/bin/bash
# static.sh ROOT xfce|bspwm: what install-zygone left in the unpacked image, against Zygone 58e488c.
set -u
R=$1 D=$2 fail=0
S=/etc/systemd/system
ok()  { echo "ok    $*"; }
bad() { echo "FAIL  $*"; fail=1; }
in_root() { sudo chroot "$R" /usr/bin/env -i PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin "$@"; }
sum() { # sum PATH SHA256
    got=$(sudo sha256sum "$R$1" 2>/dev/null | cut -d' ' -f1)
    [ "$got" = "$2" ] && ok "$1 is Zygone's" || bad "$1 sha256 is '${got}', expected $2"
}

# The two files every desktop image gets unchanged.
sum /usr/local/bin/zygone-user        1a16c8766d9174219dbb5c21c0b5cfe5c1a51ed365f9bbe954ec56c3ca809133
sum /etc/pulse/default.pa.d/zygone.pa 4cd01c7a907d5278766b17443f71b11d1b35f11f993863a0c3fdd02f08773617
if [ "$D" = xfce ]; then
    sum $S/zygone-x.service    bce327df86c739cb491c337bdfb3a7494f42e7f525bcbea96a58a4b96c04924f
    sum $S/zygone-xfce.service 10bed80ded64e0733ecd0e2e9711b2294eb5b6b99da5cf58c2835bf85d502513
    sum $S/zygone-xfce.path    e6a82db10cc0a7af9ef2cc6fea2a7bb8b2b75e97cd452f61261ec2261a9508c6
else
    # Zygone's XFCE units after install-zygone's sed, hashed on the laptop from the same commit.
    sum $S/zygone-x.service     96e5f8c4388e656cf61fb28c791e09159267bd84783ce65d61ad9e16a3196f16
    sum $S/zygone-bspwm.service d51f54a027f109e8a4fe9533e35d6d7c41b72c416bcbbe513e6c516164bc096b
    sum $S/zygone-bspwm.path    b6be3dc2d3738eac8d009de66e59d693209e92ddf06761cea38772ebf6314af8
    for f in zygone-xfce.service zygone-xfce.path; do
        sudo test -e "$R$S/$f" && bad "$f is left beside the bspwm units" || ok "no $f"
    done
fi

mode=$(sudo stat -c %a "$R/usr/local/bin/zygone-user" 2>/dev/null)
[ "$mode" = 755 ] && ok "zygone-user is 755" || bad "zygone-user mode is '$mode'"

for u in "zygone-$D.path" "zygone-$D.service"; do
    sudo test -L "$R$S/multi-user.target.wants/$u" && ok "$u is enabled" || bad "$u is not enabled"
done

# Everything the units, the helper and the session run.
progs="/usr/bin/Xwayland /usr/bin/pulseaudio /usr/bin/test /bin/sh /bin/mkdir /bin/touch"
[ "$D" = xfce ] && progs="$progs /usr/bin/startxfce4" || progs="$progs /usr/local/bin/bspwm-session"
for p in $progs; do
    in_root test -x "$p" && ok "$p" || bad "$p is missing"
done
cmds="setpriv getent id seq systemctl pactl xdpyinfo"
[ "$D" = bspwm ] && cmds="$cmds bspwm dbus-run-session"
for c in $cmds; do
    in_root sh -c "command -v $c >/dev/null" && ok "$c" || bad "$c is not in PATH"
done
sudo test -f "$R/usr/lib/tmpfiles.d/x11.conf" && ok "tmpfiles.d/x11.conf" || bad "no tmpfiles.d/x11.conf"
sudo grep -q 'default\.pa\.d' "$R/etc/pulse/default.pa" && ok "default.pa reads default.pa.d" \
    || bad "default.pa does not read default.pa.d, so zygone.pa is never loaded"

# What the commit removed.
for f in $S/xfce-autostart.service $S/bspwm-autostart.service /usr/local/bin/xfce-start \
         /usr/local/bin/bspwm-start /root/start-desktop.sh /etc/skel/start-desktop.sh; do
    sudo test -e "$R$f" && bad "$f is still in the image" || ok "no $f"
done

echo "--- systemd-analyze verify (lines that name a zygone unit fail the check)"
units="$S/zygone-x.service $S/zygone-$D.service $S/zygone-$D.path"
# shellcheck disable=SC2086
out=$(in_root systemd-analyze verify $units 2>&1)
echo "$out"
echo "$out" | grep -q 'zygone-' && bad "systemd-analyze complains about a zygone unit" || ok "systemd-analyze is quiet about them"

echo "--- versions"
in_root Xwayland -version 2>&1 | head -3
in_root pulseaudio --version
in_root systemctl --version | head -1

exit $fail
