# Time service for the LAN.  The photo frame has no clock of its own.
class homeserver::chrony {
    # "local stratum 10", as on geofront: keep answering the LAN even when
    # the upstream servers cannot be reached.
    file { '/etc/chrony/conf.d/homeserver.conf':
        ensure  => 'file',
        owner   => 'root',
        group   => 'root',
        mode    => '0644',
        content => "# Managed by Puppet.\nallow 192.168.86.0/24\nlocal stratum 10\n",
        require => Package['chrony'],
        notify  => Service['chrony'],
    }
    service { 'chrony':
        ensure  => 'running',
        enable  => true,
        require => Package['chrony'],
    }
}
# vim: ts=4 sts=4 sw=4 expandtab
