# Off-site backups: restic, through rclone, to Jottacloud.
#
# THE BACKUP POLICY IS THE PARAMETER LIST BELOW.  Edit it, commit, push, then
# "git -C /opt/puppet pull" and apply (or wait for the daily run).
#
# Every dataset of the pool is backed up, new ones included, unless listed in
# $exclude_datasets.  Each run reads from a temporary ZFS snapshot, mounted
# over the live paths in a private mount namespace, so that restic sees the
# usual /raid/... paths.
#
# Set up once, by hand, as root:
#
#   1. Put a Jottacloud "personal login token" into rclone's config:
#          rclone --config /etc/restic/rclone.conf config
#      (new remote named "jotta", type jottacloud, standard authentication).
#      rclone rewrites that file whenever it renews its credential, so Puppet
#      does not manage it.
#   2. Copy /etc/restic/password somewhere off this host.  Without it the
#      backups cannot be read.
#   3. restic-backup init
#
# Day to day:
#
#   restic-backup backup              run a backup now
#   restic-backup maintain            apply retention, prune and check
#   restic-backup snapshots           any other arguments go to restic
#   restic-backup restore latest --target /raid/restore --include /raid/photos
class homeserver::backup (
    ##### What #####

    String $pool = 'dogma',
    # Datasets left out, together with their children.
    Array[String] $exclude_datasets = [
        'dogma/Torrents',
        'dogma/zoneminder',
    ],
    # Directories outside the pool.
    Array[String] $extra_paths = ['/etc', '/home', '/opt/geofront-monitoring'],
    # restic exclude patterns, e.g. '*.tmp' or '/raid/user/*/.cache'
    Array[String] $excludes = [],

    ##### When (cron "minute hour day month weekday") #####

    String $backup_schedule   = '0 3 * * *',
    String $maintain_schedule = '0 10 * * 0',

    ##### How long snapshots are kept #####

    Integer $keep_daily   = 7,
    Integer $keep_weekly  = 5,
    Integer $keep_monthly = 12,
    Integer $keep_yearly  = 3,

    ##### Where, and tuning #####

    String $repository = 'rclone:jotta:restic-geofront',
    # Pack size in MiB.  Larger packs mean fewer files at Jottacloud.
    Integer $pack_size = 64,
    # Upload limit in KiB/s; 0 is unlimited.
    Integer $limit_upload = 0,

    ##### rclone, from rclone.org: Ubuntu's is too old for Jottacloud #####

    # To update, change both.  The checksum is that of
    # rclone-v<version>-linux-arm64.deb in
    # https://downloads.rclone.org/v<version>/SHA256SUMS
    String $rclone_version = '1.76.1',
    String $rclone_sha256  = '9265560cfed1f2aad3f1db645cc807df1d635e7d0db276343f1f5d3dd94b9163',
) {
    package { 'restic':
        ensure => 'installed',
    }

    $deb = "/var/cache/rclone-v${rclone_version}-linux-arm64.deb"
    $url = "https://downloads.rclone.org/v${rclone_version}/rclone-v${rclone_version}-linux-arm64.deb"
    exec { 'install-rclone':
        command => "/bin/sh -c 'curl -sSfL -o ${deb} ${url} && echo \"${rclone_sha256}  ${deb}\" | sha256sum -c --quiet - && dpkg -i ${deb}'",
        path    => ['/usr/sbin', '/usr/bin', '/sbin', '/bin'],
        unless  => "/bin/sh -c 'test \"$(dpkg-query -W -f=\\\${Version} rclone 2>/dev/null)\" = ${rclone_version}'",
        require => Package['curl'],
    }

    file { ['/etc/restic', '/var/cache/restic', '/var/lib/restic-backup']:
        ensure => 'directory',
        owner  => 'root',
        group  => 'root',
        mode   => '0700',
    }
    # Made on this host, once; never in git.
    exec { 'restic-password':
        command => "/bin/sh -c 'umask 077 && openssl rand -base64 32 > /etc/restic/password'",
        creates => '/etc/restic/password',
        require => File['/etc/restic'],
    }
    file { '/etc/restic/backup.conf':
        ensure  => 'file',
        owner   => 'root',
        group   => 'root',
        mode    => '0600',
        content => epp('homeserver/backup.conf.epp', {
            'repository'       => $repository,
            'pool'             => $pool,
            'exclude_datasets' => $exclude_datasets,
            'extra_paths'      => $extra_paths,
            'keep_daily'       => $keep_daily,
            'keep_weekly'      => $keep_weekly,
            'keep_monthly'     => $keep_monthly,
            'keep_yearly'      => $keep_yearly,
            'pack_size'        => $pack_size,
            'limit_upload'     => $limit_upload,
        }),
    }
    # rclone's credential changes under restic's feet: never worth restoring.
    $all_excludes = ['/etc/restic/rclone.conf'] + $excludes
    file { '/etc/restic/excludes':
        ensure  => 'file',
        owner   => 'root',
        group   => 'root',
        mode    => '0600',
        content => "# Managed by Puppet.\n${all_excludes.join("\n")}\n",
    }
    file { '/usr/local/sbin/restic-backup':
        ensure => 'file',
        owner  => 'root',
        group  => 'root',
        mode   => '0755',
        source => 'puppet:///modules/homeserver/restic-backup',
    }

    # Quiet on success; cron mails anything else to root.  Nothing is scheduled
    # until rclone has been given its Jottacloud login.
    $path = 'PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin'
    file { '/etc/cron.d/restic-backup':
        ensure  => 'file',
        owner   => 'root',
        group   => 'root',
        mode    => '0644',
        content => "# Managed by Puppet.\n${path}\n${backup_schedule} root test -s /etc/restic/rclone.conf && restic-backup backup\n${maintain_schedule} root test -s /etc/restic/rclone.conf && restic-backup maintain\n",
        require => File['/usr/local/sbin/restic-backup'],
    }
}
# vim: ts=4 sts=4 sw=4 expandtab
