class pubkeys {
    $melchior       = 'AAAAC3NzaC1lZDI1NTE5AAAAIDSAoiRQzilf40UxRVymzWR2GWTMy2XwXgSRNudEHuTx'
    $melchior_type  = 'ed25519'

    $token          = 'AAAAB3NzaC1yc2EAAAADAQABAAABAQDOn/JYZyNtv2Y3h8fCUKLG1e677nWfgDtmQZBllkHWp1ud1eQp/SZcbEMDt91gWM0zwoG/CAxkczlKjwb0R+MA0NgTb6To2xPE9da465khbDDEmIj4JU7LLKF+hoEZXAbA/VAhhqB6g104ADWKyuVlhVE6IvHVSTXAqV7OEVwRUfC9E6CcCheSV0z4ccaAxWqzIEEcQNy0ETUefIp7IjTww/fyJmzNKdcCuVNutd/409Z4frl64GYgquvQ6Ezn/xGV/nkWvM4OvRA4ADBgyRlRp28r6qyKPM4jYab0hT150iM1qav3MJSYwOavFh6FhSVY2pHyw89IZx8joytQ5lff'
    $token_type     = 'rsa'

    $pixel2         = 'AAAAB3NzaC1yc2EAAAADAQABAAABAQDQaZbYREHeM9d2JWmtVd29+4JcD1x/mSFZWcp2/QVaUUfbJOE+qWpNrSrJf+kODjctoKMO9RKU7maNy07aCqnedkno3BsqtT7XD1ZrlarcYLUHtphEpAV5dxpWkykNqM6GhQXvPuXnnfsk5nNc0oN+lirUzm5m3g9D4UiDWxmrNfWATQ8fKPxqZcYGSMFxmyETzgdB16WY92kcdAaf1yFAL18vruylAlP6wxNAmXkg+6HeO+gjXrEqs7oWVTFF4KdUZxpGwmBj/KVzUBvAbMqgfZhcsv8gaeGoCU4pNU1AJ0uCsyGOLlLBw0rAnz5LWiRZ02MPZSjtAMhQk3tgCHgl'
    $pixel2_type    = 'rsa'

    $work_laptop    = 'AAAAB3NzaC1yc2EAAAABJQAAAIEAlLhBXYmIGQC0Jf/PbhXoUnt0/v4D9lfQDa9bM9vCBt2A2FR2oBNT7J0TUyRy9zOxbO9gxKWp/qgU1wGPTAa4H/Gr5kWwMf760JBadYKYMxx5bSEHZtBdrYWcJ7joHbP9ZCN+jkFDVDJYQkilohqLMjvatMjWMIc6bJlz3I4AGeU='
    $work_laptop_type = 'rsa'

    $macbook_air    = 'AAAAB3NzaC1yc2EAAAADAQABAAABAQDPOqoxlUplXdMrIIjB/GFD40e3jOmJcBt1IVg2Xd8jczN/kj+WXpUQvUjxBdold+wfCYyqUPXyKfvmniLoTwaH2vhiqDiXonmPEv+x2KcLcPBMWJd6m4gEOFxVdbWfccVR+tPV9rr1jfYidKIRrsYhYbuybhTF+yTTPqhmZBzdtE6ExHYJHhio1xN2MbiavNX14AWuVlJZaQb707/rdHcQpymeUtk8Cs5tCOoGN5mvRrgkXY2lpYip6e4PhOG93QtARUpHFq/V2brWAeOyhBannh1a21VleUjoBW3iyiHqLT4KNcUbqKuimSfnnwJAEfLpJrVBjEUrRAmyccIvqJZ1'
    $macbook_air_type = 'rsa'

    $aws            = 'AAAAB3NzaC1yc2EAAAADAQABAAABAQCBJVQnr3XVjN/osPS03avLWUeumQ/IWEdeDcgQDGFuQFntIuAe6F2Zrs82TUp6h5z3lM71pzpIUgM1OYFz6Qx5TYB0dP/JppmHYy63qyl85o+si/XN6N0iy6MYnYQPJaCBdBtUqajrmh0mOXwZknf0gcNTa+pPPGpk2awQIxC+Yh7u28duEqHnoT6WPshPJKd10lGBamP0k0J6KSI188RIdE6n8l1KoVxAJE1NpnZhayZCHcquw6HK7iON+Rtao3VQp7GrJGAhmNZVFB++xShRhwL5CLgSWQyzpWljeLY8prypz4ZVvSLWWjvhFCHpEHy/fHqYEWzoFTVkxg5k2U8D'
    $aws_type = 'rsa'

    # FIDO2 security keys, as complete authorized_keys lines
    $titan          = 'sk-ecdsa-sha2-nistp256@openssh.com AAAAInNrLWVjZHNhLXNoYTItbmlzdHAyNTZAb3BlbnNzaC5jb20AAAAIbmlzdHAyNTYAAABBBOVYw15UuFHE1ArsirPzlQxZ52zjeVnhCWNPRLAG3TxB+g4iyPl4UVRACXTN9El/kwNdLinK3mRDLWowwTihW2oAAAAEc3NoOg== titan-framework'
    $yubikey        = 'sk-ssh-ed25519@openssh.com AAAAGnNrLXNzaC1lZDI1NTE5QG9wZW5zc2guY29tAAAAIOHIjsTe0ydE2pHiWbzb7mVlhjWM+P0fYtTwAUMyDK3PAAAABHNzaDo= yubikey-paul'
    $yubikey_backup = 'sk-ssh-ed25519@openssh.com AAAAGnNrLXNzaC1lZDI1NTE5QG9wZW5zc2guY29tAAAAIHdxvGvpJKk0vSm0cQ2kDgkzvIl00dsmE6HmPOd3xpZDAAAABHNzaDo= yubikey-backup'
}
