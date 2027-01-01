# The home server.  One class per area.
#
# $cutover selects the host's identity: false while it is still melchior,
# true once it has taken over from geofront.
class homeserver (
    Boolean $cutover,
) {
    contain homeserver::base
    contain homeserver::users
}
# vim: ts=4 sts=4 sw=4 expandtab
