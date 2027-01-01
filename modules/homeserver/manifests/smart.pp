# SMART monitoring of every disk, with self-tests, mailing root.
class homeserver::smart {
    # Schedule and temperature flags as on geofront: a short test on Sundays
    # at 02:00, a long one on the first Sunday of the month at 03:00, and a
    # report on a 5 degree change, at 45 (log) and at 50 (mail).
    # "-d removable" lets smartd start when a disk is absent.
    file { '/etc/smartd.conf':
        ensure  => 'file',
        owner   => 'root',
        group   => 'root',
        mode    => '0644',
        content => "# Managed by Puppet.\nDEVICESCAN -d removable -a -o on -S on -s (S/../../7/02|L/../(0[1-7])/7/03) -W 5,45,50 -R 5 -R 188 -m root -M exec /usr/share/smartmontools/smartd-runner\n",
        require => [Package['smartmontools'], Package['bsd-mailx']],
        notify  => Service['smartmontools'],
    }
    service { 'smartmontools':
        ensure  => 'running',
        enable  => true,
        require => Package['smartmontools'],
    }
}
# vim: ts=4 sts=4 sw=4 expandtab
