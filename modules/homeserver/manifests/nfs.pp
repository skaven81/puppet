# NFS export of the pool.
#
# "sync" is backed by the ZFS log device.  "crossmnt" is needed because each
# top-level directory is its own dataset.
class homeserver::nfs {
    $options = 'rw,sync,crossmnt,root_squash,no_subtree_check'

    # Until the cutover, also export to the host itself, for testing.
    $clients = $homeserver::cutover ? {
        true    => ['192.168.86.0/24'],
        default => ['192.168.86.0/24', '127.0.0.1'],
    }
    $client_list = $clients.map |$client| { "${client}(${options})" }.join(' ')

    file { '/etc/exports':
        ensure  => 'file',
        owner   => 'root',
        group   => 'root',
        mode    => '0644',
        content => "# Managed by Puppet.\n/raid ${client_list}\n",
        require => Package['nfs-kernel-server'],
        notify  => Exec['exportfs'],
    }

    # Never serve the empty directories under unmounted datasets.
    homeserver::wait_for_zfs { 'nfs-server': }

    service { 'nfs-server':
        ensure  => 'running',
        enable  => true,
        require => [
            Package['nfs-kernel-server'], File['/etc/exports'],
            Homeserver::Wait_for_zfs['nfs-server'], Exec['systemd-daemon-reload'],
        ],
    }

    exec { 'exportfs':
        command     => '/usr/sbin/exportfs -ra',
        refreshonly => true,
        require     => Service['nfs-server'],
    }
}
# vim: ts=4 sts=4 sw=4 expandtab
