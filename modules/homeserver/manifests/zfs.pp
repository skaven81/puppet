# The ZFS pool "dogma": dataset properties, ARC cap, event mail and snapshots.
#
# Puppet never creates or destroys the pool or an LVM volume.  It sets
# properties on the datasets and creates a dataset only if it is missing.
#
# Layout, for a rebuild by hand:
#
#   zpool create -o ashift=12 -O compression=lz4 -O atime=off -O xattr=sa \
#       -O acltype=posixacl -O mountpoint=/raid dogma raidz1 \
#       /dev/disk/by-id/ata-ST4000NM0035-1V4107_ZC18RWZT \
#       /dev/disk/by-id/ata-ST4000NM0035-1V4107_ZC18RBQY \
#       /dev/disk/by-id/ata-ST4000NM0035-1V4107_ZC13NR7Z
#   zpool add dogma log /dev/ubuntu-vg/dogma-slog
#
#   zpool add dogma cache /dev/disk/by-id/nvme-eui.ace42e0095ac4b14-part2
#
# NVMe (SK hynix BC511 256GB), GPT, not managed by Puppet:
#
#   part1    8G   swap, label nvswap (replaces /swap.img)
#   part2   rest  L2ARC of dogma; the l2arc_* parameters are at their defaults
#
#       sgdisk -n1:0:+8G -t1:8200 -c1:swap -n2:0:0 -t2:BF01 -c2:dogma-l2arc DISK
#       mkswap -L nvswap DISK-part1
#       /etc/fstab:  LABEL=nvswap none swap sw,nofail 0 0
#
# PCIe DMA on this board (Centriq QDF2400) only works with the Linux SMMU
# driver kept off.  Without this the NVMe fails to probe.  Set by hand in
# /etc/default/grub, then run update-grub:
#
#   GRUB_CMDLINE_LINUX_DEFAULT="console=ttyAMA2 initcall_blacklist=arm_smmu_driver_init"
#
# LVM volume group ubuntu-vg, on the SSD:
#
#   ubuntu-lv    100G  ext4  /
#   docker-lv     64G  xfs   /var/lib/docker   (see homeserver::docker)
#   dogma-slog    16G        ZFS log device of dogma
#   metrics-lv    20G  xfs   /var/lib/metrics
#       lvcreate -L 20G -n metrics-lv ubuntu-vg && mkfs.xfs /dev/ubuntu-vg/metrics-lv
#
# Scrub (second Sunday of the month) and TRIM (first Sunday) are scheduled by
# the distribution's /etc/cron.d/zfsutils-linux, which is left as it is.
class homeserver::zfs {
    # Local properties of each dataset, and owner, group and mode of the
    # directory at its root.
    $datasets = {
        'dogma' => {
            'props' => {
                'mountpoint'  => '/raid',
                'compression' => 'lz4',
                'atime'       => 'off',
                'xattr'       => 'sa',
                'acltype'     => 'posix',
            },
            'dir'   => ['/raid', 'skaven', 'users', '4775'],
        },
        'dogma/E-books' => {
            'props' => { 'recordsize' => '1M', 'secondarycache' => 'metadata' },
            'dir'   => ['/raid/E-books', 'skaven', 'skaven', '4775'],
        },
        'dogma/Games' => {
            'props' => { 'recordsize' => '1M', 'secondarycache' => 'metadata' },
            'dir'   => ['/raid/Games', 'skaven', 'skaven', '4775'],
        },
        'dogma/MP3s' => {
            'props' => { 'recordsize' => '1M', 'secondarycache' => 'metadata' },
            'dir'   => ['/raid/MP3s', 'skaven', 'skaven', '4775'],
        },
        'dogma/Torrents' => {
            'props' => { 'secondarycache' => 'none' },
            'dir'   => ['/raid/Torrents', 'skaven', 'skaven', '4775'],
        },
        'dogma/Video' => {
            'props' => { 'recordsize' => '1M', 'secondarycache' => 'metadata' },
            'dir'   => ['/raid/Video', 'skaven', 'skaven', '4775'],
        },
        'dogma/archive' => {
            'props' => { 'recordsize' => '1M', 'secondarycache' => 'none' },
            'dir'   => ['/raid/archive', 'skaven', 'skaven', '0755'],
        },
        'dogma/astro_photos' => {
            'props' => { 'recordsize' => '1M', 'compression' => 'zstd', 'secondarycache' => 'all' },
            'dir'   => ['/raid/astro_photos', 'skaven', 'skaven', '0755'],
        },
        'dogma/photos' => {
            'props' => { 'recordsize' => '1M', 'secondarycache' => 'all' },
            'dir'   => ['/raid/photos', 'skaven', 'skaven', '0755'],
        },
        'dogma/private' => {
            'props' => { 'recordsize' => '1M', 'secondarycache' => 'metadata' },
            'dir'   => ['/raid/private', 'skaven', 'skaven', '0700'],
        },
        'dogma/projects' => {
            'props' => { 'secondarycache' => 'all' },
            'dir'   => ['/raid/projects', 'skaven', 'skaven', '0755'],
        },
        'dogma/services' => {
            'props' => { 'secondarycache' => 'all' },
            'dir'   => ['/raid/services', 'skaven', 'skaven', '0755'],
        },
        'dogma/software' => {
            'props' => { 'recordsize' => '1M', 'secondarycache' => 'metadata' },
            'dir'   => ['/raid/software', 'skaven', 'skaven', '0755'],
        },
        'dogma/user' => {
            'props' => { 'secondarycache' => 'all' },
            'dir'   => ['/raid/user', 'root', 'root', '0755'],
        },
        'dogma/www' => {
            'props' => { 'secondarycache' => 'all' },
            'dir'   => ['/raid/www', 'skaven', 'users', '4775'],
        },
        'dogma/zoneminder' => {
            'props' => { 'recordsize' => '1M', 'quota' => '250G', 'secondarycache' => 'metadata' },
            'dir'   => ['/raid/zoneminder', 'www-data', 'www-data', '0755'],
        },
    }

    $datasets.each |$dataset, $conf| {
        zfs { $dataset:
            ensure  => 'present',
            require => Package['zfsutils-linux'],
            *       => $conf['props'],
        }
        exec { "zfs-mount ${dataset}":
            command => "/usr/sbin/zfs mount ${dataset}",
            unless  => "/usr/bin/test \"$(/usr/sbin/zfs get -H -o value mounted ${dataset})\" = yes",
            require => Zfs[$dataset],
        }
        # Only once mounted, so that nothing is ever set on (or created in) the
        # empty directory underneath.
        [$path, $owner, $group, $mode] = $conf['dir']
        file { $path:
            ensure  => 'directory',
            owner   => $owner,
            group   => $group,
            mode    => $mode,
            require => Exec["zfs-mount ${dataset}"],
        }
    }

    # Used by the services that must not run on empty directories, through
    # homeserver::wait_for_zfs.
    $dataset_names = $datasets.keys
    file { '/usr/local/sbin/check-zfs-mounts':
        ensure  => 'file',
        owner   => 'root',
        group   => 'root',
        mode    => '0755',
        content => epp('homeserver/check-zfs-mounts.epp', { 'datasets' => $dataset_names }),
    }
    # ARC cap: at boot from modprobe.d, and now through sysfs.
    $arc_max = 16 * 1024 * 1024 * 1024
    file { '/etc/modprobe.d/zfs.conf':
        ensure  => 'file',
        owner   => 'root',
        group   => 'root',
        mode    => '0644',
        content => "options zfs zfs_arc_max=${arc_max}\n",
    }
    exec { 'set-zfs-arc-max':
        command => "/bin/sh -c 'echo ${arc_max} > /sys/module/zfs/parameters/zfs_arc_max'",
        unless  => "/usr/bin/test \"$(/usr/bin/cat /sys/module/zfs/parameters/zfs_arc_max)\" = ${arc_max}",
        require => Package['zfsutils-linux'],
    }

    # ZFS event daemon: mail to root
    file { '/etc/zfs/zed.d/zed.rc':
        ensure  => 'file',
        owner   => 'root',
        group   => 'root',
        mode    => '0644',
        content => epp('homeserver/zed.rc.epp'),
        require => Package['zfsutils-linux'],
        notify  => Service['zfs-zed'],
    }
    service { 'zfs-zed':
        ensure => 'running',
        enable => true,
    }

    # Snapshots
    file { '/etc/sanoid':
        ensure => 'directory',
        owner  => 'root',
        group  => 'root',
        mode   => '0755',
    }
    file { '/etc/sanoid/sanoid.conf':
        ensure  => 'file',
        owner   => 'root',
        group   => 'root',
        mode    => '0644',
        content => epp('homeserver/sanoid.conf.epp'),
        require => Package['sanoid'],
    }
    service { 'sanoid.timer':
        ensure  => 'running',
        enable  => true,
        require => File['/etc/sanoid/sanoid.conf'],
    }
}
# vim: ts=4 sts=4 sw=4 expandtab
