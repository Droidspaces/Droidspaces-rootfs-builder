# Dockerfile (Arch Linux - Plasma Mobile GUI)
# Stage 1: Build and customize the rootfs for development
ARG TARGETPLATFORM
FROM ogarcia/archlinux AS customizer

# Copy custom scripts first
COPY scripts/download-firmware /usr/local/bin/

# Copy our bashrc script to the rootfs
COPY scripts/bashrc.sh /etc/profile.d/ds-aliases.sh

# Make scripts executable
RUN chmod +x /usr/local/bin/download-firmware /etc/profile.d/ds-aliases.sh

# Files that pacman leaves out, now and on every upgrade:
# - powerdevil's start. It dims and turns off the screen, and holds the brightness, which are all Android's. In
#   Zygone a screen that KWin turned off stays as a dimmed picture that takes a double tap to come back
# - the Wi-Fi page of Plasma Mobile's first start, which stays empty
# - two helpers for the tray icons and the menu bar of X11 programs, as Plasma Mobile has neither
# - the icons of programs for a terminal or for developers
# They go under the first [options] alone: Arch Linux ARM's pacman.conf has two.
RUN sed -i -e '0,/^\[options\]/{//r /dev/stdin' -e '}' /etc/pacman.conf <<'EOF'
NoExtract = etc/xdg/autostart/powerdevil.desktop
NoExtract = usr/share/plasma/mobileinitialstart/org.kde.plasma.mobileinitialstart.wifi/*
NoExtract = etc/xdg/autostart/xembedsniproxy.desktop etc/xdg/autostart/gmenudbusmenuproxy.desktop
NoExtract = usr/share/applications/btop.desktop usr/share/applications/micro.desktop
NoExtract = usr/share/applications/vim.desktop usr/share/applications/lstopo.desktop
NoExtract = usr/share/applications/qdbusviewer.desktop usr/share/applications/org.kde.kate.desktop
EOF

# Update base system and install everything in a single layer.
RUN pacman -Syu --noconfirm && \
    pacman -S --noconfirm \
    # Core utilities
    bash \
    dialog \
    coreutils \
    file \
    findutils \
    grep \
    sed \
    gawk \
    # diffutils: Essential on Debian, a separate package here - apply.sh needs cmp
    diffutils \
    curl \
    wget \
    ca-certificates \
    bash-completion \
    # systemd includes udev, networkd, resolved
    systemd \
    dbus \
    # Compression tools
    zip \
    unzip \
    7zip \
    bzip2 \
    xz \
    tar \
    gzip \
    # System tools
    htop \
    btop \
    vim \
    nano \
    micro \
    git \
    sudo \
    openssh \
    net-tools \
    iptables \
    iputils \
    iproute2 \
    bind \
    usbutils \
    pciutils \
    lsof \
    psmisc \
    procps-ng \
    fastfetch \
    kmod \
    # Wireless networking tools for hotspot functionality
    iw \
    # Logging & Rotation
    logrotate \
    # Audio (the daemon plays into Zygone's speaker pipe; libpulse ships pactl)
    pulseaudio \
    libpulse \
    # Plasma Mobile. Xwayland is for programs that know X11 only
    plasma-mobile \
    plasma-settings \
    plasma-keyboard \
    plasma-nm \
    plasma-pa \
    kscreen \
    upower \
    xorg-xwayland \
    xdg-desktop-portal-kde \
    # Its apps
    angelfish \
    qmlkonsole \
    dolphin \
    kwrite \
    okular \
    koko \
    elisa \
    kalk \
    kclock \
    kweather \
    calindori \
    # Themes and fonts
    breeze-gtk \
    breeze-icons \
    noto-fonts \
    noto-fonts-emoji \
    ttf-jetbrains-mono \
    # User directories, permissions
    xdg-utils \
    xdg-user-dirs \
    polkit \
    && pacman -Scc --noconfirm

# ============================================================
# Wire up Plasma Mobile.
# ============================================================

# Plasma Mobile and sound come up on Zygone's screen with Zygone's zygone-desktop
COPY scripts/install-zygone /usr/local/bin/install-zygone
RUN chmod +x /usr/local/bin/install-zygone && install-zygone startplasmamobile

RUN <<'EOF_RUN'
set -eu

# Plasma Mobile 6.8.4 opens no app switcher on Qt 6.12, and a swipe up then leaves the app stuck.
# This is KDE's own fix, from its Plasma/6.8 branch. A version that has it already stays as it is.
sed -i 's/function setTaskOffsetValue(value: int, /function setTaskOffsetValue(value, /' \
    /usr/share/kwin/effects/mobiletaskswitcher/contents/ui/TaskList.qml

# Quick settings and settings pages for what is Android's, or what a desktop inside Zygone cannot do. The quick
# settings wait under Settings > Shell > Quick Settings.
q=org.kde.plasma.quicksetting
cat > /etc/xdg/plasmamobilerc << EOF
[QuickSettings]
enabledQuickSettings=$q.settingsapp,$q.audio,$q.darkmode,$q.donotdisturb,$q.screenshot,$q.powermenu,$q.keyboardtoggle,$q.battery,$q.autohidepanels,$q.docked
disabledQuickSettings=$q.wifi,$q.mobiledata,$q.bluetooth,$q.airplanemode,$q.hotspot,$q.flashlight,$q.screenrotation,$q.record,$q.nightcolor,$q.caffeine,$q.waydroid,$q.kscreenosd

[Device]
device=droidspaces
EOF

# Where the status bar's clock and icons go, in Plasma Mobile's own file for that. Without it a phone's round corners cut
# them off. No package owns the file, so an upgrade leaves it alone.
cat > /usr/share/plasma-mobile-device-presets/droidspaces.conf << 'EOF'
# For a phone with round corners and a camera notch. At Zygone's scale of 200%, 1 here is 2 pixels of the panel.
[Device]
name=Droidspaces

[Panels][Top]
# As deep as the notch. The clock and the icons are in the middle of it
statusBarHeight=40
# To the clock and to the icons, on top of Plasma's own 12
leftPadding=16
rightPadding=16
EOF
cat > /etc/xdg/kdeglobals << 'EOF'
[KDE Control Module Restrictions]
kcm_mobile_wifi=false
kcm_mobile_hotspot=false
kcm_mobile_power=false
kcm_cellular_network=false
kcm_waydroidintegration=false
EOF

# No index of all files: it reads them in the background, on a phone that Android already keeps busy.
# "balooctl6 enable" turns it on.
cat > /etc/xdg/baloofilerc << 'EOF'
[Basic Settings]
Indexing-Enabled=false
EOF

# The battery's level comes from UPower, which asks for a user namespace and does not start on a kernel without them
mkdir -p /etc/systemd/system/upower.service.d
printf '[Service]\nPrivateUsers=no\n' > /etc/systemd/system/upower.service.d/no-user-namespace.conf

# The power menu ends or restarts the container, for a desktop user in wheel. Android stays on.
cat > /etc/polkit-1/rules.d/10-droidspaces-power.rules << 'EOF'
polkit.addRule(function(action, subject) {
    if (/^org\.freedesktop\.login1\.(power-off|reboot)(-|$)/.test(action.id) && subject.isInGroup("wheel"))
        return polkit.Result.YES;
});
EOF

# The browser's sandbox is made of user namespaces, and without them it does not start at all.
# startplasmamobile reads /etc/profile.
cat > /etc/profile.d/qtwebengine.sh << 'EOF'
unshare -U true 2>/dev/null || export QTWEBENGINE_DISABLE_SANDBOX=1
EOF
EOF_RUN

# ============================================================
# Android / Droidspaces container compatibility fixes.
# ============================================================

# Configure legacy iptables (MANDATORY for Android compatibility)
RUN ln -sf /usr/bin/iptables-legacy /usr/bin/iptables && \
    ln -sf /usr/bin/ip6tables-legacy /usr/bin/ip6tables && \
    ln -sf /usr/bin/arptables-legacy /usr/bin/arptables && \
    ln -sf /usr/bin/ebtables-legacy /usr/bin/ebtables

# Configure locales, environment, SSH, and user directories
RUN sed -i '/en_US.UTF-8/s/^# //' /etc/locale.gen && \
    locale-gen && \
    echo "LANG=en_US.UTF-8" > /etc/locale.conf && \
    # Configure SSH (Disable Root Login)
    mkdir -p /var/run/sshd && \
    sed -i 's/#PermitRootLogin prohibit-password/PermitRootLogin no/' /etc/ssh/sshd_config && \
    sed -i 's/#PasswordAuthentication yes/PasswordAuthentication yes/' /etc/ssh/sshd_config && \
    # Create default user directories
    xdg-user-dirs-update

# Fix DHCP in the container
RUN mkdir -p /etc/systemd/network && \
    cat <<'EOF' > /etc/systemd/network/10-eth-dhcp.network
[Match]
Name=eth*

[Network]
DHCP=yes
IPv6AcceptRA=yes

[DHCPv4]
UseDNS=yes
UseDomains=yes
RouteMetric=100
EOF

# Apply Android compatibility fixes (Systemd and Udev)
RUN <<EOF_RUN
# --- 1. General Fixes ---
# Android network group setup (required for socket access on Android kernels)
grep -q '^aid_inet:' /etc/group    || echo 'aid_inet:x:3003:'    >> /etc/group
grep -q '^aid_net_raw:' /etc/group || echo 'aid_net_raw:x:3004:' >> /etc/group
grep -q '^aid_net_admin:' /etc/group || echo 'aid_net_admin:x:3005:' >> /etc/group

# Root permissions for Android hardware access
usermod -a -G aid_inet,aid_net_raw,input,video,tty root || true

# Arch doesn't have _apt user by default, but if some tool creates it:
grep -q '^_apt:' /etc/passwd && usermod -g aid_inet _apt || true

# --- 2. Systemd-Specific Fixes ---
# Mask problematic services for Android kernels
ln -sf /dev/null /etc/systemd/system/systemd-networkd-wait-online.service
ln -sf /dev/null /etc/systemd/system/systemd-journald-audit.socket

# Journald configuration (skip Audit, KMsg, etc)
cat >> /etc/systemd/journald.conf << 'EOT'
[Journal]
ReadKMsg=no
Audit=no
Storage=volatile
EOT

mkdir -p /etc/systemd/journald.conf.d
cat > /etc/systemd/journald.conf.d/ds-logging.conf << 'EOT'
[Journal]
SystemMaxUse=200M
RuntimeMaxUse=200M
MaxRetentionSec=7day
MaxLevelStore=info
EOT

# Enable essential services. NetworkManager comes with Plasma and stays off: it does not know a container's kind of
# network, and Plasma's network sign has a red cross with it and without it
mkdir -p /etc/systemd/system/multi-user.target.wants
GUEST_SYSTEMD_PATH="/usr/lib/systemd/system"
for service in dbus.service systemd-udevd.service systemd-resolved.service systemd-networkd.service; do
    if [ -f "$GUEST_SYSTEMD_PATH/$service" ]; then
        ln -sf "$GUEST_SYSTEMD_PATH/$service" "/etc/systemd/system/multi-user.target.wants/$service"
    fi
done

# Disable power button handling in systemd-logind
mkdir -p /etc/systemd/logind.conf.d
cat > /etc/systemd/logind.conf.d/99-power-key.conf << 'EOF'
[Login]
HandlePowerKey=ignore
HandleSuspendKey=ignore
HandleHibernateKey=ignore
HandlePowerKeyLongPress=ignore
HandlePowerKeyLongPressHibernate=ignore
EOF

# Apply udev overrides
# 1. Trigger override (Prevents coldplugging Android hardware)
mkdir -p /etc/systemd/system/systemd-udev-trigger.service.d
cat > /etc/systemd/system/systemd-udev-trigger.service.d/override.conf << 'EOF'
[Service]
ExecStart=
ExecStart=-/usr/bin/udevadm trigger --subsystem-match=usb --subsystem-match=block --subsystem-match=input --subsystem-match=tty --subsystem-match=net
EOF

# 2. Read-only path overrides to prevent failures
for unit in systemd-udevd.service systemd-udev-trigger.service systemd-udev-settle.service systemd-udevd-kernel.socket systemd-udevd-control.socket; do
    mkdir -p "/etc/systemd/system/${unit}.d"
    printf "[Unit]\nConditionPathIsReadWrite=\n" > "/etc/systemd/system/${unit}.d/99-readonly-fix.conf"
done

# Keep network services out of host and none modes; every mode with its own
# network needs a DHCP client, so list the modes to skip, not the ones to run in
# Prevents cellular network breakage when running in host network mode
for unit in NetworkManager.service dhcpcd.service systemd-resolved.service systemd-networkd.service; do
    if [ -f "$GUEST_SYSTEMD_PATH/$unit" ] || [ -f "/etc/systemd/system/multi-user.target.wants/$unit" ]; then
        mkdir -p "/etc/systemd/system/${unit}.d"
        cat > "/etc/systemd/system/${unit}.d/99-netmode-limit.conf" << 'EOF'
[Service]
ExecCondition=
ExecCondition=/bin/sh -c "grep -q '^net_mode=' /run/droidspaces/container.config && ! grep -qE '^net_mode=(host|none)$' /run/droidspaces/container.config"
EOF
    fi
done

# Configure logrotate for Android
if [ -f /etc/logrotate.conf ]; then
    sed -i 's/^#maxsize.*/maxsize 50M/' /etc/logrotate.conf
    if ! grep -q "maxsize 50M" /etc/logrotate.conf; then
        echo "maxsize 50M" >> /etc/logrotate.conf
    fi
fi

# Mark fixes as completed
echo "Post-extraction fixes applied on $(date)" > /etc/droidspaces
EOF_RUN

# ============================================================
# GPU (custom Mesa for Adreno: freedreno + turnip).
# ============================================================

# Install custom mesa from lfdevs/mesa-for-android-container
COPY scripts/install-mesa /usr/local/bin/install-mesa
RUN chmod +x /usr/local/bin/install-mesa && install-mesa

# Final cleanup of the pacman cache
RUN pacman -Scc --noconfirm && \
    rm -rf /var/cache/pacman/pkg/*

# Stage 2: Export to scratch for extraction
FROM scratch AS export
LABEL droidspaces.name="Arch Linux - Plasma Mobile" \
      droidspaces.distro="Arch" \
      droidspaces.description="Arch Linux rootfs with Plasma Mobile, KDE's phone interface, shown on the phone's screen by Zygone. Needs an Adreno GPU with DESKTOP_GPU=turnip. Runs on Kernel 5.10 and above only." \
      droidspaces.author="Droidspaces developers"

# Copy the entire filesystem from the customizer stage
COPY --from=customizer / /
