# Host side of the monitoring stack.  The stack itself (Docker, its configs and
# the collector script) lives in /opt/geofront-monitoring, a git repository of
# its own that the restic backup includes.  It is started by hand once:
# see its README.md.
class homeserver::monitoring {
    $repo = '/opt/geofront-monitoring'

    # Data, on the metrics volume (homeserver::docker), owned by the users the
    # containers run as.
    file { '/var/lib/metrics/textfile':
        ensure  => 'directory',
        owner   => 'root',
        group   => 'root',
        mode    => '0755',
        require => Mount['/var/lib/metrics'],
    }
    $container_users = {
        'prometheus'   => 65534,
        'alertmanager' => 65534,
        'grafana'      => 472,
    }
    $container_users.each |$name, $uid| {
        file { "/var/lib/metrics/${name}":
            ensure  => 'directory',
            owner   => $uid,
            group   => $uid,
            require => Mount['/var/lib/metrics'],
        }
    }

    # Pushover keys: never in git.  Puppet makes the (empty) files and keeps
    # them readable to Alertmanager and to the mail forwarder (nobody), only.
    file { $repo:
        ensure => 'directory',
        owner  => 'root',
        group  => 'root',
        mode   => '0755',
    }
    file { "${repo}/secrets":
        ensure => 'directory',
        owner  => 'root',
        group  => 'nogroup',
        mode   => '0750',
    }
    file { ["${repo}/secrets/pushover_user_key", "${repo}/secrets/pushover_api_token"]:
        ensure => 'file',
        owner  => 'root',
        group  => 'nogroup',
        mode   => '0640',
    }

    # What containers cannot see.  Output goes to syslog, not to cron's mail:
    # root's mail is sent to Pushover, and an alert already covers failures.
    file { '/etc/cron.d/geofront-monitoring':
        ensure  => 'file',
        owner   => 'root',
        group   => 'root',
        mode    => '0644',
        content => "# Managed by Puppet.\nPATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin\n* * * * * root ${repo}/collector/collect.py 2>&1 | logger -t geofront-collect\n",
        require => File['/var/lib/metrics/textfile'],
    }
}
# vim: ts=4 sts=4 sw=4 expandtab
