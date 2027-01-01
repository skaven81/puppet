# Identity, packages, apt sources, updates and kernel modules.
class homeserver::base {
    $cutover = $homeserver::cutover

    # Time zone.  cron reads it at start, so restart it on a change.
    $timezone = 'America/Los_Angeles'
    exec { 'set-timezone':
        command => "/usr/bin/timedatectl set-timezone ${timezone}",
        unless  => "/usr/bin/test \"$(/usr/bin/readlink -f /etc/localtime)\" = /usr/share/zoneinfo/${timezone}",
        notify  => Service['cron'],
    }
    service { 'cron':
        ensure => 'running',
        enable => true,
    }

    # Hostname and /etc/hosts
    if $cutover {
        $hostname = 'geofront'
        # The FQDN has to be the first name on the line, or `hostname -f`
        # returns a short name and postfix gets confused about which domains
        # it should relay.
        $host_line = '192.168.86.50 geofront.logastro.com geofront geofront.spectrum.local'
    } else {
        $hostname = 'melchior'
        $host_line = '127.0.1.1 melchior'
    }
    file { '/etc/hosts':
        ensure  => 'file',
        owner   => 'root',
        group   => 'root',
        mode    => '0644',
        content => @("HOSTS"),
            127.0.0.1 localhost
            ${host_line}

            # The following lines are desirable for IPv6 capable hosts
            ::1     ip6-localhost ip6-loopback
            fe00::0 ip6-localnet
            ff00::0 ip6-mcastprefix
            ff02::1 ip6-allnodes
            ff02::2 ip6-allrouters
            | HOSTS
    }
    exec { 'set-hostname':
        command => "/usr/bin/hostnamectl set-hostname ${hostname}",
        unless  => "/usr/bin/test \"$(/usr/bin/hostnamectl --static)\" = ${hostname}",
        require => File['/etc/hosts'],
    }

    file { '/user':
        ensure => 'link',
        target => '/raid/user',
    }

    # Notified by the classes that write systemd units.
    exec { 'systemd-daemon-reload':
        command     => '/usr/bin/systemctl daemon-reload',
        refreshonly => true,
    }

    # apt sources besides Ubuntu's own
    file { '/usr/share/keyrings/claude-desktop-archive-keyring.asc':
        ensure => 'file',
        owner  => 'root',
        group  => 'root',
        mode   => '0644',
        source => 'puppet:///modules/homeserver/claude-desktop-archive-keyring.asc',
        notify => Exec['apt-update'],
    }
    file { '/etc/apt/sources.list.d/claude-desktop.list':
        ensure  => 'file',
        owner   => 'root',
        group   => 'root',
        mode    => '0644',
        content => "deb [arch=amd64,arm64 signed-by=/usr/share/keyrings/claude-desktop-archive-keyring.asc] https://downloads.claude.ai/claude-desktop/apt/stable stable main\n",
        require => File['/usr/share/keyrings/claude-desktop-archive-keyring.asc'],
        notify  => Exec['apt-update'],
    }
    exec { 'apt-update':
        command     => '/usr/bin/apt-get update',
        refreshonly => true,
    }
    Exec['apt-update'] -> Package <| |>

    # On a fresh install, postfix would default to an "Internet Site" that
    # listens on every interface.  Start it as local-only instead.
    exec { 'preseed-postfix':
        command => '/bin/sh -c "echo postfix postfix/main_mailer_type select Local only | /usr/bin/debconf-set-selections"',
        unless  => '/usr/bin/dpkg-query -W postfix',
        before  => Package['postfix'],
    }

    # Packages installed deliberately, on top of Ubuntu's server install
    package { [
        'bsd-mailx', 'cargo', 'chrony', 'clang', 'curl', 'docker-buildx',
        'docker-compose-v2', 'docker.io', 'efibootmgr', 'fio', 'git', 'glow',
        'iftop', 'iotop', 'ipmitool', 'libclang-dev', 'libnfs-utils',
        'libpam0g-dev', 'libsasl2-modules', 'libssl-dev', 'mmc-utils',
        'nfs-common', 'nfs-kernel-server', 'openssh-server', 'pkg-config',
        'postfix', 'puppet-agent', 'qemu-user-binfmt', 'samba', 'sanoid',
        'smartmontools', 'smbclient', 'unattended-upgrades', 'vim', 'whois',
        'wsdd',
        'zfsutils-linux',
    ]:
        ensure => 'installed',
    }

    # Puppet runs with "puppet apply"; there is no server for the agent.
    service { 'puppet':
        ensure  => 'stopped',
        enable  => false,
        require => Package['puppet-agent'],
    }

    # Unattended upgrades.  Which origins are upgraded is left at the
    # distribution's default (50unattended-upgrades).
    file { '/etc/apt/apt.conf.d/20auto-upgrades':
        ensure  => 'file',
        owner   => 'root',
        group   => 'root',
        mode    => '0644',
        content => "APT::Periodic::Update-Package-Lists \"1\";\nAPT::Periodic::Unattended-Upgrade \"1\";\n",
        require => Package['unattended-upgrades'],
    }
    service { 'unattended-upgrades':
        ensure  => 'running',
        enable  => true,
        require => Package['unattended-upgrades'],
    }

    # IPMI (BMC sensors)
    file { '/etc/modules-load.d/ipmi.conf':
        ensure  => 'file',
        owner   => 'root',
        group   => 'root',
        mode    => '0644',
        content => "ipmi_devintf\nipmi_ssif\n",
        notify  => Exec['load-ipmi-modules'],
    }
    exec { 'load-ipmi-modules':
        command     => '/usr/sbin/modprobe -a ipmi_devintf ipmi_ssif',
        refreshonly => true,
    }
}
# vim: ts=4 sts=4 sw=4 expandtab
