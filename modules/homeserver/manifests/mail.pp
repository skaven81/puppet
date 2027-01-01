# Outbound mail: postfix on loopback, relaying through Gmail.  Mail for root
# (ZED, smartd, cron) goes to the user's Gmail address.
#
# /etc/postfix/password is a secret and is placed by hand, root-only:
#
#   [smtp.gmail.com]:587 <gmail account>:<app password>
#
# The next apply runs postmap on it.  Until then mail waits in the queue.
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
        content => "# Managed by Puppet.\npostmaster: root\nroot: paul.krizak@gmail.com\n",
        require => Package['postfix'],
    }
    exec { 'newaliases':
        command => '/usr/bin/newaliases',
        unless  => '/usr/bin/test /etc/aliases.db -nt /etc/aliases',
        require => [File['/etc/aliases'], File['/etc/postfix/main.cf']],
    }

    # Permissions only; Puppet never creates the password file.
    file { ['/etc/postfix/password', '/etc/postfix/password.db']:
        owner   => 'root',
        group   => 'root',
        mode    => '0600',
        require => Package['postfix'],
    }
    # A compile-time warning, so that it does not count as a change.
    if ! find_file('/etc/postfix/password') {
        warning('/etc/postfix/password is missing; mail stays queued until it is placed by hand')
    }
    # Compare contents, not times: a file copied into place can carry an mtime
    # older than password.db.
    exec { 'postmap-password':
        command => '/bin/sh -c "umask 077 && /usr/sbin/postmap hash:/etc/postfix/password && /usr/bin/sha256sum /etc/postfix/password > /etc/postfix/password.sha256"',
        onlyif  => '/usr/bin/test -s /etc/postfix/password',
        unless  => '/bin/sh -c "test -e /etc/postfix/password.db && sha256sum --status -c /etc/postfix/password.sha256"',
        require => File['/etc/postfix/password'],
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
