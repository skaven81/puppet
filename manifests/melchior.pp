# Manifest for melchior, the Ubuntu host that replaces geofront.
#
#   puppet apply --modulepath=/opt/puppet/modules \
#       /opt/puppet/manifests/melchior.pp

# false: the host is melchior, running alongside geofront for testing.
# true:  the host takes over geofront's identity.
$cutover = false

class { 'homeserver':
    cutover => $cutover,
}
