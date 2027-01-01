# Docker engine (Ubuntu's docker.io, compose and buildx, declared in
# homeserver::base) and its storage.
class homeserver::docker {
    # Images, layers and volumes are all on their own logical volume; see
    # homeserver::zfs for the LVM layout.
    file { '/var/lib/docker':
        ensure => 'directory',
    }
    mount { '/var/lib/docker':
        ensure  => 'mounted',
        device  => '/dev/ubuntu-vg/docker-lv',
        fstype  => 'xfs',
        options => 'defaults',
        dump    => 0,
        pass    => 1,
        require => File['/var/lib/docker'],
    }

    file { '/etc/containerd':
        ensure => 'directory',
        owner  => 'root',
        group  => 'root',
        mode   => '0755',
    }
    file { '/etc/containerd/config.toml':
        ensure  => 'file',
        owner   => 'root',
        group   => 'root',
        mode    => '0644',
        content => "version = 3\nroot = \"/var/lib/docker/containerd\"\n",
        require => Mount['/var/lib/docker'],
        notify  => Service['containerd'],
    }
    file { '/etc/docker':
        ensure => 'directory',
        owner  => 'root',
        group  => 'root',
        mode   => '0755',
    }
    file { '/etc/docker/daemon.json':
        ensure  => 'file',
        owner   => 'root',
        group   => 'root',
        mode    => '0644',
        content => "{\n  \"log-driver\": \"json-file\",\n  \"log-opts\": {\n    \"max-size\": \"20m\",\n    \"max-file\": \"5\"\n  }\n}\n",
        notify  => Service['docker'],
    }

    # Neither starts without the volume, and dockerd not without the ZFS
    # datasets that containers bind-mount.
    ['containerd', 'docker'].each |$unit| {
        file { "/etc/systemd/system/${unit}.service.d/docker-lv.conf":
            ensure  => 'file',
            owner   => 'root',
            group   => 'root',
            mode    => '0644',
            content => "[Unit]\nRequiresMountsFor=/var/lib/docker\n",
            notify  => Exec['systemd-daemon-reload'],
        }
    }
    file { '/etc/systemd/system/containerd.service.d':
        ensure => 'directory',
        owner  => 'root',
        group  => 'root',
        mode   => '0755',
    }
    homeserver::wait_for_zfs { 'docker': }

    service { 'containerd':
        ensure  => 'running',
        enable  => true,
        require => [Mount['/var/lib/docker'], Exec['systemd-daemon-reload']],
    }
    service { 'docker':
        ensure  => 'running',
        enable  => true,
        require => [
            Package['docker.io'], Service['containerd'],
            Homeserver::Wait_for_zfs['docker'], Exec['systemd-daemon-reload'],
        ],
    }

    # State of the HomeServices containers that stays on the SSD.  The
    # containers set ownership and mode themselves.
    file { ['/var/lib/homeservices', '/var/lib/homeservices/zm-mariadb',
            '/var/lib/homeservices/zm-dumps']:
        ensure => 'directory',
    }

    # Room for monitoring data, so that it cannot fill /.  The volume is
    # created by hand.
    file { '/var/lib/metrics':
        ensure => 'directory',
    }
    mount { '/var/lib/metrics':
        ensure  => 'mounted',
        device  => '/dev/ubuntu-vg/metrics-lv',
        fstype  => 'xfs',
        options => 'defaults,nofail',
        dump    => 0,
        pass    => 2,
        require => File['/var/lib/metrics'],
    }
}
# vim: ts=4 sts=4 sw=4 expandtab
