# Make a systemd service wait for the ZFS datasets, and refuse to start unless
# every one of them is mounted.  Declare homeserver::zfs first.
#
# The title is the unit name without ".service".  Notify or order the
# Service resource yourself.
define homeserver::wait_for_zfs {
    $dropin_dir = "/etc/systemd/system/${title}.service.d"

    file { $dropin_dir:
        ensure => 'directory',
        owner  => 'root',
        group  => 'root',
        mode   => '0755',
    }
    file { "${dropin_dir}/wait-for-zfs.conf":
        ensure  => 'file',
        owner   => 'root',
        group   => 'root',
        mode    => '0644',
        content => "[Unit]\nRequires=zfs-mount.service\nAfter=zfs-mount.service zfs.target\n\n[Service]\nExecStartPre=/usr/local/sbin/check-zfs-mounts\n",
        require => File['/usr/local/sbin/check-zfs-mounts'],
        notify  => Exec['systemd-daemon-reload'],
    }
}
# vim: ts=4 sts=4 sw=4 expandtab
