# Scheduled jobs: the daily Puppet run, the ZoneMinder database dump and the
# astro photo cleanup.  Cron mails any output to root.
class homeserver::cron {
    $path = 'PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin'

    # Puppet is applied from a root-owned clone on the system disk, so that it
    # does not depend on the pool it configures.  It is only cloned if it is
    # missing; updating it ("git -C /opt/puppet pull") is done by hand.
    exec { 'clone-puppet':
        command => '/usr/bin/git clone https://github.com/skaven81/puppet.git /opt/puppet',
        creates => '/opt/puppet/.git',
        require => Package['git'],
    }

    file { '/etc/cron.d/puppet-apply':
        ensure  => 'file',
        owner   => 'root',
        group   => 'root',
        mode    => '0644',
        content => "# Managed by Puppet.\n${path}\n0 12 * * * root puppet apply --color=false --modulepath=/opt/puppet/modules /opt/puppet/manifests/melchior.pp 2>&1 | grep -v -e 'Compiled catalog' -e 'Applied catalog'\n",
        require => Exec['clone-puppet'],
    }

    # ZoneMinder database dump, onto the pool so that it is snapshotted.
    file { '/usr/local/sbin/zm-db-dump':
        ensure => 'file',
        owner  => 'root',
        group  => 'root',
        mode   => '0755',
        source => 'puppet:///modules/homeserver/zm-db-dump',
    }
    # The dumps hold camera credentials.
    file { '/raid/services/zoneminder-db-dumps':
        ensure  => 'directory',
        owner   => 'root',
        group   => 'root',
        mode    => '0700',
        require => Exec['zfs-mount dogma/services'],
    }
    $zm_dump_args = $homeserver::cutover ? {
        true    => ' --cutover',
        default => '',
    }
    file { '/etc/cron.d/zm-db-dump':
        ensure  => 'file',
        owner   => 'root',
        group   => 'root',
        mode    => '0644',
        content => "# Managed by Puppet.\n${path}\n30 2 * * * root /usr/local/sbin/zm-db-dump${zm_dump_args}\n",
        require => File['/usr/local/sbin/zm-db-dump'],
    }

    # Only once this host has taken over: until then geofront cleans up, and
    # the photos here are a copy.
    $astro_cleanup = $homeserver::cutover ? {
        true    => 'file',
        default => 'absent',
    }
    file { '/etc/cron.d/astro-cleanup':
        ensure  => $astro_cleanup,
        owner   => 'root',
        group   => 'root',
        mode    => '0644',
        content => "# Managed by Puppet.\n${path}\n47 4 * * 0 root mountpoint -q /raid/astro_photos && find /raid/astro_photos -name 'DELETE*' -delete\n",
    }
}
# vim: ts=4 sts=4 sw=4 expandtab
