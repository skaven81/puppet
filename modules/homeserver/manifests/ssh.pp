# SSH takes keys only.  sshd uses the first value it reads, so this file has
# to sort before 50-cloud-init.conf.
class homeserver::ssh {
    file { '/etc/ssh/sshd_config.d/10-homeserver.conf':
        ensure       => 'file',
        owner        => 'root',
        group        => 'root',
        mode         => '0644',
        content      => @(SSHD),
            # Managed by Puppet.
            PasswordAuthentication no
            KbdInteractiveAuthentication no
            PermitRootLogin prohibit-password
            AllowUsers skaven root
            | SSHD
        validate_cmd => '/usr/sbin/sshd -t -f %',
        require      => Package['openssh-server'],
        notify       => Exec['reload-sshd'],
    }
    # Reload only, and only if the whole configuration is valid.  If sshd is
    # not running (socket activation), it reads the file when it next starts.
    exec { 'reload-sshd':
        command     => '/bin/sh -c "/usr/sbin/sshd -t && { ! /usr/bin/systemctl is-active --quiet ssh || /usr/bin/systemctl reload ssh; }"',
        refreshonly => true,
    }
}
# vim: ts=4 sts=4 sw=4 expandtab
