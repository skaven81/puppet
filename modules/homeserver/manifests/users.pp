# Accounts and SSH authorized_keys.
#
# The password hashes are salted yescrypt.  They are for console login and
# sudo only; SSH does not accept passwords.
class homeserver::users {
    include ::pubkeys

    user { 'root':
        ensure   => 'present',
        uid      => 0,
        shell    => '/bin/bash',
        home     => '/root',
        password => '$y$jFT$fSj4oTdH89nrJp7BZHFnK0$FmCFQrn/xFBHVtsIWz1bJ3gQo..vcJpb0PwwzWTjGf/',
    }

    # skaven's home stays on the system disk, so logins do not depend on the pool
    group { 'skaven':
        ensure => 'present',
        gid    => 1000,
    }
    user { 'skaven':
        ensure     => 'present',
        uid        => 1000,
        gid        => 'skaven',
        comment    => 'Paul Krizak',
        shell      => '/bin/bash',
        home       => '/home/skaven',
        managehome => false,
        password   => '$y$jFT$GsL255TYW5rxb7pOc9UxP0$V56ixTI/GXf7f6zfVQbvrOfbOoTQWx4NA8NumqIHP34',
        groups     => ['adm', 'cdrom', 'sudo', 'dip', 'plugdev', 'users', 'lxd', 'docker'],
        membership => 'minimum',
        # creates the docker group
        require    => Package['docker.io'],
    }

    # lori has files and a Samba share, but no shell login
    group { 'lori':
        ensure => 'present',
        gid    => 500,
    }
    user { 'lori':
        ensure     => 'present',
        uid        => 500,
        gid        => 'lori',
        shell      => '/usr/sbin/nologin',
        home       => '/raid/user/lori',
        managehome => false,
        groups     => ['users'],
        membership => 'minimum',
    }

    # The whole of each file is managed, so that any other key is removed.
    $security_keys = "${pubkeys::titan}\n${pubkeys::yubikey}\n${pubkeys::yubikey_backup}\n"
    $melchior_root_key = "ssh-${pubkeys::melchior_type} ${pubkeys::melchior} root@melchior\n"

    file { '/root/.ssh':
        ensure => 'directory',
        owner  => 'root',
        group  => 'root',
        mode   => '0700',
    }
    file { '/root/.ssh/authorized_keys':
        ensure  => 'file',
        owner   => 'root',
        group   => 'root',
        mode    => '0600',
        content => "${melchior_root_key}${security_keys}",
    }
    file { '/home/skaven/.ssh':
        ensure  => 'directory',
        owner   => 'skaven',
        group   => 'skaven',
        mode    => '0700',
        require => User['skaven'],
    }
    file { '/home/skaven/.ssh/authorized_keys':
        ensure  => 'file',
        owner   => 'skaven',
        group   => 'skaven',
        mode    => '0600',
        content => $security_keys,
        require => User['skaven'],
    }
}
# vim: ts=4 sts=4 sw=4 expandtab
