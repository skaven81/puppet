# The home server.  One class per area.
#
# $cutover selects the host's identity: false while it is still melchior,
# true once it has taken over from geofront.
class homeserver (
    Boolean $cutover,
) {
    contain homeserver::base
    contain homeserver::users
    contain homeserver::zfs
    contain homeserver::docker
    contain homeserver::nfs
    contain homeserver::samba
    contain homeserver::chrony
    contain homeserver::mail
    contain homeserver::smart
    contain homeserver::cron
    contain homeserver::network
    contain homeserver::ssh
    contain homeserver::sudo_rssh
    contain homeserver::backup

    Class['homeserver::zfs'] -> Class['homeserver::docker']
    Class['homeserver::zfs'] -> Class['homeserver::nfs']
    Class['homeserver::zfs'] -> Class['homeserver::samba']
    Class['homeserver::users'] -> Class['homeserver::samba']
    Class['homeserver::base'] -> Class['homeserver::mail']
    Class['homeserver::zfs'] -> Class['homeserver::cron']
    Class['homeserver::users'] -> Class['homeserver::network']
    Class['homeserver::users'] -> Class['homeserver::ssh']
    Class['homeserver::base'] -> Class['homeserver::sudo_rssh']
    Class['homeserver::base'] -> Class['homeserver::backup']
    Class['homeserver::zfs'] -> Class['homeserver::backup']
}
# vim: ts=4 sts=4 sw=4 expandtab
