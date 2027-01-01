# Samba shares, and wsdd so that Windows finds the host without SMB1.
#
# The password database is not managed: it holds password hashes, which are
# secrets.  On a new host, add each account with "smbpasswd -a <user>", or
# import an old smbpasswd file with "pdbedit -i smbpasswd:<file> -e tdbsam".
class homeserver::samba {
    $netbios_name = $homeserver::cutover ? {
        true    => 'FILESERVER',
        default => 'MELCHIOR',
    }

    file { '/etc/samba/smb.conf':
        ensure       => 'file',
        owner        => 'root',
        group        => 'root',
        mode         => '0644',
        content      => epp('homeserver/smb.conf.epp', { 'netbios_name' => $netbios_name }),
        validate_cmd => '/usr/bin/testparm -s %',
        require      => Package['samba'],
        notify       => Service['smbd', 'nmbd'],
    }

    # Never serve the empty directories under unmounted datasets.
    homeserver::wait_for_zfs { 'smbd': }

    service { 'smbd':
        ensure  => 'running',
        enable  => true,
        require => [
            Package['samba'], Homeserver::Wait_for_zfs['smbd'],
            Exec['systemd-daemon-reload'],
        ],
    }
    service { 'nmbd':
        ensure  => 'running',
        enable  => true,
        require => Package['samba'],
    }

    # Permissions only; Puppet does not create the file.
    file { '/var/lib/samba/private/passdb.tdb':
        owner   => 'root',
        group   => 'root',
        mode    => '0600',
        require => Package['samba'],
    }
    ['skaven', 'lori'].each |$user| {
        exec { "samba-account-missing-${user}":
            command   => "/bin/echo 'WARNING: no Samba password for ${user}; run: smbpasswd -a ${user}'",
            unless    => "/usr/bin/pdbedit -L -u ${user}",
            logoutput => true,
            loglevel  => 'warning',
            require   => [Package['samba'], User[$user]],
        }
    }

    # The wsdd package ships no systemd unit.  Its AppArmor profile forbids
    # reading /etc/passwd, so systemd drops the privileges, not wsdd.
    file { '/etc/systemd/system/wsdd.service':
        ensure  => 'file',
        owner   => 'root',
        group   => 'root',
        mode    => '0644',
        content => epp('homeserver/wsdd.service.epp', { 'netbios_name' => $netbios_name }),
        require => Package['wsdd'],
        notify  => [Exec['systemd-daemon-reload'], Service['wsdd']],
    }
    service { 'wsdd':
        ensure  => 'running',
        enable  => true,
        require => [File['/etc/systemd/system/wsdd.service'], Exec['systemd-daemon-reload']],
    }
}
# vim: ts=4 sts=4 sw=4 expandtab
