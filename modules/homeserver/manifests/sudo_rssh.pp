# sudo with a forwarded security key (libpam_rssh), with the password as the
# fallback.  The module is built from upstream by pam-rssh-update, which
# follows the newest final release.
class homeserver::sudo_rssh {
    include ::pubkeys

    user { 'rsshbuild':
        ensure     => 'present',
        system     => true,
        home       => '/var/lib/pam-rssh/build',
        managehome => false,
        shell      => '/usr/sbin/nologin',
    }
    # For the updater's test of a new module.
    package { 'pamtester':
        ensure => 'installed',
    }
    file { '/usr/local/sbin/pam-rssh-update':
        ensure => 'file',
        owner  => 'root',
        group  => 'root',
        mode   => '0755',
        source => 'puppet:///modules/homeserver/pam-rssh-update',
    }
    # The build dependencies are installed by homeserver::base.
    exec { 'pam-rssh-update':
        command => '/usr/local/sbin/pam-rssh-update',
        onlyif  => '/usr/local/sbin/pam-rssh-update --check',
        timeout => 1800,
        require => [User['rsshbuild'], Package['pamtester'], File['/usr/local/sbin/pam-rssh-update']],
    }

    # The keys that may approve sudo.  Root-owned, so that a program running
    # as the user cannot add one.
    file { '/etc/authorized_keys':
        ensure => 'directory',
        owner  => 'root',
        group  => 'root',
        mode   => '0755',
    }
    file { '/etc/authorized_keys/skaven.keys':
        ensure  => 'file',
        owner   => 'root',
        group   => 'root',
        mode    => '0644',
        content => "${pubkeys::titan}\n${pubkeys::yubikey}\n${pubkeys::yubikey_backup}\n",
    }

    file { '/etc/sudoers.d/ssh_agent':
        ensure       => 'file',
        owner        => 'root',
        group        => 'root',
        mode         => '0440',
        content      => "# Managed by Puppet.\nDefaults env_keep += \"SSH_AUTH_SOCK\"\n",
        validate_cmd => '/usr/sbin/visudo -cf %',
    }

    ['sudo', 'sudo-i'].each |$service| {
        file { "/etc/pam.d/${service}":
            ensure  => 'file',
            owner   => 'root',
            group   => 'root',
            mode    => '0644',
            source  => "puppet:///modules/homeserver/pam-${service}",
            require => [File['/etc/authorized_keys/skaven.keys'], File['/etc/sudoers.d/ssh_agent']],
        }
    }
}
# vim: ts=4 sts=4 sw=4 expandtab
