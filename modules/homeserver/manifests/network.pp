# Network configuration, and the files of the BMC proxy.
class homeserver::network {
    # No IPv6 on any network interface, so that it cannot be a way in that the
    # IPv4 setup does not cover.  ::1 on loopback stays; some programs expect it.
    file { '/etc/sysctl.d/90-disable-ipv6.conf':
        ensure  => 'file',
        owner   => 'root',
        group   => 'root',
        mode    => '0644',
        content => "# Managed by Puppet.\nnet.ipv6.conf.all.disable_ipv6 = 1\nnet.ipv6.conf.default.disable_ipv6 = 1\nnet.ipv6.conf.lo.disable_ipv6 = 0\n",
        notify  => Exec['disable-ipv6'],
    }
    exec { 'disable-ipv6':
        command     => '/usr/sbin/sysctl -q -p /etc/sysctl.d/90-disable-ipv6.conf',
        refreshonly => true,
    }

    # netplan is left alone until the cutover, so that the address does not
    # change underneath a running test.  "dhcp-identifier: mac" makes the
    # router's reservation (by MAC address) apply.  Puppet only checks the
    # syntax; it takes effect at the next boot or "netplan apply".
    if $homeserver::cutover {
        file { '/etc/netplan/00-installer-config.yaml':
            ensure  => 'file',
            owner   => 'root',
            group   => 'root',
            mode    => '0600',
            content => epp('homeserver/netplan.yaml.epp'),
            notify  => Exec['netplan-generate'],
        }
        exec { 'netplan-generate':
            command     => '/usr/sbin/netplan generate',
            refreshonly => true,
        }
    }

    # bmc-proxy is run by hand with "docker compose", never by Puppet.  Its
    # files are the user's: only ownership and permissions are managed, and a
    # missing one is reported, not created.
    $bmc = '/home/skaven/bmc-proxy'
    $bmc_files = {
        "${bmc}/compose.yaml"    => '0644',
        "${bmc}/nginx.conf"      => '0644',
        "${bmc}/certs/proxy.crt" => '0644',
        "${bmc}/certs/proxy.key" => '0600',
    }
    file { [$bmc, "${bmc}/certs"]:
        owner => 'skaven',
        group => 'skaven',
        mode  => '0755',
    }
    $bmc_files.each |$path, $mode| {
        file { $path:
            owner => 'skaven',
            group => 'skaven',
            mode  => $mode,
        }
        if ! find_file($path) {
            warning("${path} is missing; bmc-proxy needs it")
        }
    }
}
# vim: ts=4 sts=4 sw=4 expandtab
