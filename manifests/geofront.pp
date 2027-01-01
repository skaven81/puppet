# Manifest for geofront (Ubuntu, formerly "melchior").  The previous Rocky
# host's manifest is geofront-old.pp.
#
#   puppet apply --modulepath=/opt/puppet/modules \
#       /opt/puppet/manifests/geofront.pp

# true: this host holds geofront's identity.
$cutover = true

class { 'homeserver':
    cutover => $cutover,
}
