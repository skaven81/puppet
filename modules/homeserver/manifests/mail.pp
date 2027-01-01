# Local mail only: postfix on loopback, root's mail (ZED, smartd, cron) in
# /var/mail/root.  Read it as root with `mail`.
class homeserver::mail {
    if $homeserver::cutover {
        $myhostname = 'geofront.logastro.com'
        $mydestination = '$myhostname, geofront, localhost.$mydomain, localhost'
    } else {
        $myhostname = 'melchior'
        $mydestination = '$myhostname, localhost.localdomain, localhost'
    }

    file { '/etc/postfix/main.cf':
        ensure  => 'file',
        owner   => 'root',
        group   => 'root',
        mode    => '0644',
        content => epp('homeserver/main.cf.epp', {
            'myhostname'    => $myhostname,
            'mydestination' => $mydestination,
        }),
        require => Package['postfix'],
    }

    file { '/etc/aliases':
        ensure  => 'file',
        owner   => 'root',
        group   => 'root',
        mode    => '0644',
        content => "# Managed by Puppet.\npostmaster: root\n",
        require => Package['postfix'],
    }
    exec { 'newaliases':
        command => '/usr/bin/newaliases',
        unless  => '/usr/bin/test /etc/aliases.db -nt /etc/aliases',
        require => [File['/etc/aliases'], File['/etc/postfix/main.cf']],
    }

    # Restart, too, when the host's name changes.
    service { 'postfix':
        ensure    => 'running',
        enable    => true,
        require   => [Package['postfix'], Exec['newaliases']],
        subscribe => [File['/etc/postfix/main.cf'], File['/etc/hosts'], Exec['set-hostname']],
    }
}
# vim: ts=4 sts=4 sw=4 expandtab
