# OpenWrt 24.10 minimal rootfs for VirtualAP container mode (Droidspaces NAT).
# Android kernels lack nf_tables, so this drops fw4/nftables for iptables-legacy
# + fw3 (the stack VirtualAP's provision_openwrt() expects).

ARG OPENWRT_VERSION=24.10.7

# Stage 1: official ARMv7 rootfs as a file source (non-standard platform tag, no RUN here)
FROM --platform=linux/arm_cortex-a15_neon-vfpv4 openwrt/rootfs:armsr-armv7-${OPENWRT_VERSION} AS owrt

# Stage 2: customize on scratch (=build arch) so opkg below runs armv7 binaries under QEMU
FROM scratch AS customizer
COPY --from=owrt / /

RUN <<EOF_RUN
set -e
mkdir -p /var/lock /var/run /tmp
opkg update

# Swap fw4/nftables for fw3/iptables-legacy (Android kernel has x_tables, not nf_tables)
opkg remove --force-depends \
    firewall4 nftables-json \
    kmod-nft-offload kmod-nft-nat kmod-nft-fib kmod-nft-core || true
opkg install iptables-zz-legacy ip6tables-zz-legacy firewall coreutils-base64
ln -sf /usr/sbin/iptables-legacy  /usr/sbin/iptables
ln -sf /usr/sbin/ip6tables-legacy /usr/sbin/ip6tables

# Android AID groups: root needs these or the kernel blocks AF_INET sockets
grep -q '^aid_inet:'      /etc/group || echo 'aid_inet:x:3003:root'      >> /etc/group
grep -q '^aid_net_raw:'   /etc/group || echo 'aid_net_raw:x:3004:root'   >> /etc/group
grep -q '^aid_net_admin:' /etc/group || echo 'aid_net_admin:x:3005:root' >> /etc/group

# Confirm root's group membership via usermod, then drop shadow-utils
opkg install shadow-utils
usermod -a -G aid_inet,aid_net_raw root || true
opkg remove --force-depends shadow-utils

# Upstream over eth0 (Droidspaces NAT); VirtualAP adds vaplan0 LAN at start time,
# USB Arsenal's gateway mode hands the cable to the container as usb0
cat > /etc/config/network <<'NETEOF'
config interface 'loopback'
	option device 'lo'
	option proto 'static'
	option ipaddr '127.0.0.1'
	option netmask '255.0.0.0'

config interface 'wan'
	option device 'eth0'
	option proto 'dhcp'

# IPv6 upstream. Droidspaces NAT sends router advertisements on eth0, so this
# comes up by SLAAC. sourcefilter 0: netifd otherwise installs "default from
# <prefix>" routes, which need CONFIG_IPV6_SUBTREES, and Android kernels do not
# have it. The route silently fails to install and IPv6 never leaves the router.
config interface 'wan6'
	option device 'eth0'
	option proto 'dhcpv6'
	option reqaddress 'try'
	option reqprefix 'auto'
	option sourcefilter '0'

# Droidspaces gateway mode plugs every client's cable into eth1. This is their
# router: static v4, plus a /64 out of the ULA below for SLAAC and DHCPv6.
config interface 'Containers'
	option device 'eth1'
	option proto 'static'
	option ipaddr '192.168.41.1'
	option netmask '255.255.255.0'
	option ip6assign '64'

# USB Arsenal's gateway mode (tether --gateway) plugs the USB cable in as usb0.
# Same shape as Containers: static v4 and a /64 out of the ULA.
config interface 'usb'
	option device 'usb0'
	option proto 'static'
	option ipaddr '192.168.43.1'
	option netmask '255.255.255.0'
	option ip6assign '64'
NETEOF

# Every server option is spelled out: odhcpd's first-boot script only fills
# them in on a section named 'lan', and recreates that section if it is gone.
# ra_default 2: with only a ULA and no public prefix odhcpd advertises a router
# lifetime of 0, clients never get an IPv6 default route, and the NAT66 below
# is never reached.
uci batch <<'DHCPEOF'
set dhcp.Containers=dhcp
set dhcp.Containers.interface='Containers'
set dhcp.Containers.start='100'
set dhcp.Containers.limit='150'
set dhcp.Containers.leasetime='12h'
set dhcp.Containers.dhcpv4='server'
set dhcp.Containers.dhcpv6='server'
set dhcp.Containers.ra='server'
set dhcp.Containers.ra_slaac='1'
add_list dhcp.Containers.ra_flags='managed-config'
add_list dhcp.Containers.ra_flags='other-config'
set dhcp.Containers.ra_default='2'
set dhcp.usb=dhcp
set dhcp.usb.interface='usb'
set dhcp.usb.start='100'
set dhcp.usb.limit='150'
set dhcp.usb.leasetime='12h'
set dhcp.usb.dhcpv4='server'
set dhcp.usb.dhcpv6='server'
set dhcp.usb.ra='server'
set dhcp.usb.ra_slaac='1'
add_list dhcp.usb.ra_flags='managed-config'
add_list dhcp.usb.ra_flags='other-config'
set dhcp.usb.ra_default='2'
commit dhcp
DHCPEOF

cat > /etc/hotplug.d/net/30-droidspaces-claim <<'CLAIMEOF'
# netifd claims a hot-plugged device on its "add" uevent, which the kernel sends
# before the name resolves. When netifd gets there first the claim fails with
# DEVICE_CLAIM_FAILED and is never retried, so a Droidspaces gateway's eth1,
# plugged in when the first client starts, could stay down for good. procd runs
# this after that window, so ask netifd once more.
[ "$ACTION" = add ] || exit 0
for i in $(ubus call network.interface dump | jsonfilter -e "@.interface[@.device='$INTERFACE' && @.up=false && @.autostart=true].interface"); do
	logger -t droidspaces "retrying the claim of $INTERFACE for $i"
	ubus call network.interface."$i" up
done
CLAIMEOF

# Upstream hands us one address and no delegated prefix, so LAN interfaces are
# numbered from our own ULA (option ip6assign on the interface) and NAT66'd out
# of eth0. The prefix is random per install, generated on first boot.
cat > /etc/uci-defaults/90-droidspaces-ula <<'ULAEOF'
uci -q get network.globals.ula_prefix >/dev/null && exit 0
r=$(hexdump -n 5 -e '5/1 "%02x"' /dev/urandom)
uci set network.globals=globals
uci set network.globals.ula_prefix="fd$(echo "$r" | cut -c1-2):$(echo "$r" | cut -c3-6):$(echo "$r" | cut -c7-10)::/48"
uci commit network
ULAEOF

# fw3 has no masq6. This include puts the NAT66 rule in and survives reloads.
cat > /etc/firewall.nat6 <<'NAT6EOF'
ip6tables -t nat -C POSTROUTING -o eth0 -j MASQUERADE 2>/dev/null ||
	ip6tables -t nat -A POSTROUTING -o eth0 -j MASQUERADE
NAT6EOF

# fw3 zones: vaplan and usb live in an isolated 'guest' zone (NOT lan) so
# hotspot and USB clients reach only the internet (guest -> masqueraded
# wan/eth0) and never other containers on lan. input REJECT blocks router services by default; we
# punch holes below for DHCP + DNS (needed for a lease) and LuCI (admin UI).
cat > /etc/config/firewall <<'FWEOF'
config defaults
	option syn_flood '1'
	option input 'ACCEPT'
	option output 'ACCEPT'
	option forward 'REJECT'

config zone
	option name 'lan'
	option input 'ACCEPT'
	option output 'ACCEPT'
	option forward 'ACCEPT'

config zone
	option name 'guest'
	list network 'vaplan'
	list network 'usb'
	option input 'REJECT'
	option output 'ACCEPT'
	option forward 'DROP'

# Gateway clients get the internet and DNS/DHCP from the router, nothing else
config zone
	option name 'Containers'
	list network 'Containers'
	option input 'REJECT'
	option output 'ACCEPT'
	option forward 'REJECT'

config zone
	option name 'wan'
	list network 'wan'
	list network 'wan6'
	option input 'REJECT'
	option output 'ACCEPT'
	option forward 'REJECT'
	option masq '1'
	option mtu_fix '1'

config forwarding
	option src 'lan'
	option dest 'wan'

config forwarding
	option src 'guest'
	option dest 'wan'

config forwarding
	option src 'Containers'
	option dest 'wan'

# Guest clients need DHCP + DNS from the router itself (input is REJECT)
config rule
	option name 'Allow-DHCP-Guest'
	option src 'guest'
	option proto 'udp'
	option dest_port '67-68'
	option target 'ACCEPT'

config rule
	option name 'Allow-DNS-Guest'
	option src 'guest'
	option proto 'tcp udp'
	option dest_port '53'
	option target 'ACCEPT'

# DHCPv6 and the ICMPv6 that SLAAC needs are covered by the src '*' rules below
config rule
	option name 'Allow-DHCP-Containers'
	option src 'Containers'
	option proto 'udp'
	option dest_port '67-68'
	option family 'ipv4'
	option target 'ACCEPT'

config rule
	option name 'Allow-DNS-Containers'
	option src 'Containers'
	option proto 'tcp udp'
	option dest_port '53'
	option target 'ACCEPT'

# LuCI reachable from the hotspot (password-protected); router services otherwise blocked
config rule
	option name 'Allow-LuCI-Guest'
	option src 'guest'
	option proto 'tcp'
	option dest_port '80 443'
	option target 'ACCEPT'

config rule
	option name 'Allow-DHCP-Renew'
	option src 'wan'
	option proto 'udp'
	option dest_port '68'
	option family 'ipv4'
	option target 'ACCEPT'

config rule
	option name 'Allow-Ping'
	option src 'wan'
	option proto 'icmp'
	option icmp_type 'echo-request'
	option family 'ipv4'
	option target 'ACCEPT'

config rule
	option name 'Allow-LuCI-Droidspaces'
	option src 'wan'
	option src_ip '172.28.0.0/16'
	option proto 'tcp'
	option dest_port '80 443'
	option target 'ACCEPT'

# IPv6 cannot work without neighbour discovery and router advertisements, and
# every zone here rejects input. src '*' covers the wan (our own RA from
# Droidspaces) and any LAN zone (clients soliciting this router).
config rule
	option name 'Allow-ICMPv6-Input'
	option src '*'
	option proto 'icmp'
	list icmp_type 'echo-request'
	list icmp_type 'echo-reply'
	list icmp_type 'destination-unreachable'
	list icmp_type 'packet-too-big'
	list icmp_type 'time-exceeded'
	list icmp_type 'bad-header'
	list icmp_type 'unknown-header-type'
	list icmp_type 'router-solicitation'
	list icmp_type 'neighbour-solicitation'
	list icmp_type 'router-advertisement'
	list icmp_type 'neighbour-advertisement'
	option family 'ipv6'
	option target 'ACCEPT'

config rule
	option name 'Allow-DHCPv6'
	option src '*'
	option proto 'udp'
	option dest_port '546 547'
	option family 'ipv6'
	option target 'ACCEPT'

config include 'nat6'
	option path '/etc/firewall.nat6'
	option reload '1'
FWEOF

echo 'net.ipv4.ip_forward=1' > /etc/sysctl.d/30-virtualap.conf

# debugfs has one superblock for the whole machine. Mounting it here without a
# mode option resets the host's /sys/kernel/debug to 0700, and Android's
# webview_zygote then dies on its next fork: Chrome and WebView stay broken
# until the phone reboots. Nothing in this image needs debugfs.
sed -i '/-t debugfs debugfs/d' /etc/init.d/boot
if grep -q debugfs /etc/init.d/boot; then echo "debugfs mount still in /etc/init.d/boot"; exit 1; fi

# procd's ujail builds each jail's /dev with mknod, which an unprivileged
# Droidspaces container (a user namespace) refuses, so every jailed service
# (dnsmasq, odhcpd...) crash-loops and the LAN gets no DHCP or DNS. procd runs
# a service unjailed when /sbin/ujail is missing, so this sets it aside at boot
# when mknod is refused and puts it back when it works: a privileged container,
# or one converted back, keeps its jails.
cat > /etc/init.d/droidspaces-ujail <<'UJAILEOF'
#!/bin/sh /etc/rc.common
# Droidspaces: ujail builds each jail's /dev with mknod, which an unprivileged
# container (a user namespace) refuses, and procd runs services unjailed when
# /sbin/ujail is missing. Without it those services also lose procd's seccomp
# profiles; the container's own namespace and seccomp still hold them.
START=11

boot() {
	if mknod /tmp/.ds-ujail-probe c 1 3 2>/dev/null; then
		rm -f /tmp/.ds-ujail-probe
		[ -e /sbin/ujail.droidspaces-off ] && mv /sbin/ujail.droidspaces-off /sbin/ujail
	else
		[ -e /sbin/ujail ] && mv /sbin/ujail /sbin/ujail.droidspaces-off
	fi
	return 0
}
UJAILEOF
chmod 755 /etc/init.d/droidspaces-ujail
mkdir -p /etc/rc.d
ln -sf ../init.d/droidspaces-ujail /etc/rc.d/S11droidspaces-ujail
echo "Droidspaces/VirtualAP OpenWrt image built on $(date)" > /etc/droidspaces

# Trim opkg lists; keep /tmp (resolv.conf symlink + tmpfs at runtime)
rm -rf /var/opkg-lists/* 2>/dev/null || true
EOF_RUN

# Stage 3: flatten to scratch for export
FROM scratch AS export
LABEL droidspaces.name="OpenWrt 24.10 - Minimal (iptables-legacy)" \
      droidspaces.distro="OpenWrt" \
      droidspaces.description="Minimal OpenWrt 24.10 router rootfs built for Android kernels: nftables/fw4 stripped out in favor of iptables-legacy + fw3, with full firewall (NAT, zones, masquerade) working. Tuned for VirtualAP's managed-hotspot (container) mode, and serves Droidspaces gateway-mode clients on eth1 and USB Arsenal's gateway mode on usb0 out of the box." \
      droidspaces.author="Droidspaces developers"
COPY --from=customizer / /
