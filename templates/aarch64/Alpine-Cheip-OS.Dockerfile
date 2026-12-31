# Dockerfile (Cheip OS on Alpine Linux)
# Stage 1: Build Cheip OS' shell, so that no compiler lands in the image. Alpine 3.23's own Rust is too old for it
FROM rust:1.101-alpine3.23 AS cheip
RUN apk add --no-cache \
    git \
    build-base \
    pkgconf \
    fontconfig-dev \
    libxkbcommon-dev \
    gstreamer-dev \
    gst-plugins-base-dev
COPY scripts/cheip/build-cheip scripts/cheip/zygone.patch /tmp/
RUN /tmp/build-cheip /tmp/zygone.patch

# Stage 2: Build and customize the rootfs (Cheip OS - Alpine Linux)
ARG TARGETPLATFORM
FROM alpine:3.23 AS customizer

# Install key packages
RUN apk update && apk upgrade && \
    apk add \
    # Core utilities
    bash \
    coreutils \
    file \
    findutils \
    grep \
    sed \
    gawk \
    curl \
    wget \
    ca-certificates \
    tzdata \
    bash-completion \
    shadow \
    sudo \
    # Networking & SSH
    openssh \
    net-tools \
    iptables-legacy \
    iputils \
    iproute2 \
    # System monitoring
    procps \
    htop \
    # DHCP client + openrc
    dhcpcd \
    openrc \
    busybox-extras \
    # What the shell loads
    fontconfig \
    libxkbcommon \
    xkeyboard-config \
    wayland-libs-client \
    wayland-libs-cursor \
    wayland-libs-egl \
    mesa-egl \
    mesa-gles \
    mesa-dri-gallium \
    # Music and videos
    gst-plugins-base \
    gst-plugins-good \
    gst-libav \
    # Sound, with the mixer that the shell's volume uses
    pulseaudio \
    pulseaudio-utils \
    alsa-utils \
    alsa-plugins-pulse \
    # Its browser, and the Linux apps of its Store
    webkit2gtk-6.0 \
    gtk4.0 \
    py3-gobject3 \
    adwaita-icon-theme \
    font-dejavu \
    dbus \
    xdg-desktop-portal \
    bubblewrap \
    gnome-keyring \
    # PDF pages in Files, and the voice of Maps
    mupdf-tools \
    espeak-ng \
    # Root for its helper
    doas \
    && rm -rf /var/cache/apk/*

# Copy custom scripts
COPY scripts/bashrc.sh /etc/profile.d/ds-aliases.sh

# Make scripts executable
RUN chmod +x /etc/profile.d/ds-aliases.sh

# Configure environment
RUN mkdir -p /var/run/sshd && \
    sed -i 's/#PermitRootLogin prohibit-password/PermitRootLogin no/' /etc/ssh/sshd_config && \
    sed -i 's/#PasswordAuthentication yes/PasswordAuthentication yes/' /etc/ssh/sshd_config

# Cheip OS, and what runs it on Zygone's screen
COPY --from=cheip /out/ /
COPY scripts/cheip/cheip-helper /usr/libexec/cheip/cheip-helper
COPY scripts/cheip/cheip-session /usr/local/bin/cheip-session
COPY scripts/cheip/zygone-cheip.initd /etc/init.d/zygone-cheip
COPY scripts/cheip/zygone-cheip.confd /etc/conf.d/zygone-cheip
COPY scripts/install-zygone /usr/local/bin/install-zygone
RUN chmod +x /usr/libexec/cheip/cheip-helper /usr/local/bin/cheip-session /etc/init.d/zygone-cheip \
        /usr/local/bin/install-zygone && \
    install-zygone cheip

# Apply Android compatibility fixes
RUN <<EOF_RUN
# --- 1. General Fixes ---
# Android network group setup (required for socket access on Android kernels)
grep -q '^aid_inet:' /etc/group    || echo 'aid_inet:x:3003:'    >> /etc/group
grep -q '^aid_net_raw:' /etc/group || echo 'aid_net_raw:x:3004:' >> /etc/group
grep -q '^aid_net_admin:' /etc/group || echo 'aid_net_admin:x:3005:' >> /etc/group

# Root permissions for Android hardware access
usermod -a -G aid_inet,aid_net_raw,input,video,tty root || true

# Configure legacy iptables (MANDATORY for Android compatibility)
ln -sf /usr/sbin/iptables-legacy /usr/sbin/iptables && \
ln -sf /usr/sbin/ip6tables-legacy /usr/sbin/ip6tables && \
ln -sf /usr/sbin/arptables-legacy /usr/sbin/arptables && \
ln -sf /usr/sbin/ebtables-legacy /usr/sbin/ebtables

# Tell OpenRC it's in an LXC-style container.
# This suppresses the hwdrivers/machine-id "needs dev" warnings without
# disabling anything useful. In hw-access mode, devtmpfs/sys are mounted
# by Droidspaces before init runs, so OpenRC never tries to manage them
# anyway - rc_sys="lxc" just stops it from complaining about their absence.
sed -i 's/^#\?rc_sys=.*/rc_sys="lxc"/' /etc/rc.conf

# Remove "dev" dependency from machine-id init script to prevent boot warnings
if [ -f /etc/init.d/machine-id ]; then
    sed -i 's/need root dev/need root/' /etc/init.d/machine-id
fi

# Fix inittab:
# 1. Remove useless tty1-6 (no VTs in a container)
# 2. Add console getty for the Droidspaces foreground console
# 3. Add console to securetty so root login is allowed
sed -i '/^tty[1-6]::/d' /etc/inittab
grep -q 'console::respawn' /etc/inittab || \
    echo 'console::respawn:/sbin/getty 38400 console' >> /etc/inittab
grep -q '^console$' /etc/securetty || echo 'console' >> /etc/securetty

# Wire up dhcpcd to the default runlevel by creating the symlink manually
# (rc-update can't run inside a Dockerfile build - no /run/openrc yet)
mkdir -p /etc/runlevels/default
ln -sf /etc/init.d/dhcpcd /etc/runlevels/default/dhcpcd

# Same for sshd if we want it on boot
ln -sf /etc/init.d/sshd /etc/runlevels/default/sshd

# Replace dhcpcd init script to stay out of host and none network modes
# This is the OpenRC equivalent of systemd's ExecCondition - if the container
# is running in host network mode, dhcpcd is cleanly skipped at boot to prevent
# cellular network breakage and kernel panics on Android interfaces.
cat > /etc/init.d/dhcpcd << 'INITEOF'
#!/sbin/openrc-run

description="DHCP Client Daemon"

command="/sbin/dhcpcd"
# --nodev: udev never announces a device born in the container's namespace,
# and dhcpcd would wait on it forever where udev runs
command_args="-q -B --nodev ${command_args:-}"
command_background="true"
pidfile="/run/dhcpcd/pid"

depend() {
	provide net
	need localmount
	use logger network
	after bootmisc modules
	before dns
}

start_pre() {
	# Not in host mode (cellular breakage) or none mode (no eth0)
	if ! grep -qs '^net_mode=' /run/droidspaces/container.config ||
		grep -qsE '^net_mode=(host|none)$' /run/droidspaces/container.config; then
		einfo "Skipping dhcpcd: host or none network mode"
		return 1
	fi
	checkpath -d /run/dhcpcd
}
INITEOF
chmod +x /etc/init.d/dhcpcd

# Additionally whitelist only container veth interfaces (eth*) in dhcpcd.conf
# as defense-in-depth against Android-internal interfaces (rmnet*, dit*, epdg*, etc.)
if [ -f /etc/dhcpcd.conf ]; then
    echo "allowinterfaces eth*" >> /etc/dhcpcd.conf
fi

# --- 2. Cheip OS ---
# Its shell runs as a user, and only its helper gets root. wheel is the group that Cheip OS uses for that. Not in
# input, video or audio: the shell gets all three from Zygone, and leaves the phone's own devices alone
useradd -m -s /bin/bash -G aid_inet,aid_net_raw,wheel cheip
mkdir -p /etc/doas.d
echo 'permit nopass :wheel as root cmd /usr/libexec/cheip/cheip-helper' > /etc/doas.d/cheip.conf
chmod 600 /etc/doas.d/cheip.conf

# Programs that only know ALSA, and the shell's volume, go through PulseAudio
cat > /etc/asound.conf << 'ASOUNDEOF'
pcm.!default pulse
ctl.!default pulse
ASOUNDEOF

# GTK's programs without window buttons, as in Cheip OS' own session: the shell closes them
for v in 3.0 4.0; do
    mkdir -p "/etc/gtk-$v"
    printf '[Settings]\ngtk-decoration-layout=\n' > "/etc/gtk-$v/settings.ini"
done

# The system bus, and Cheip OS once Zygone's screen is there
ln -sf /etc/init.d/dbus /etc/runlevels/default/dbus
ln -sf /etc/init.d/zygone-cheip /etc/runlevels/default/zygone-cheip

# Mark fixes as completed
echo "Post-extraction fixes applied on $(date)" > /etc/droidspaces
EOF_RUN

# Final cleanup
RUN rm -rf /var/cache/apk/*

# Stage 3: Export to scratch for extraction
FROM scratch AS export
LABEL droidspaces.name="Alpine Linux v3.23 - Cheip OS" \
      droidspaces.distro="Alpine" \
      droidspaces.description="Alpine Linux v3.23 rootfs with the Cheip OS phone interface, shown on the phone's screen by Zygone." \
      droidspaces.author="Droidspaces developers"

# Copy the entire filesystem from the customizer stage
COPY --from=customizer / /
