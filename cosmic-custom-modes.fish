#!/usr/bin/env fish
# Rebuild COSMIC with custom display modes on top of the cosmic-epoch COPR.
# Compiles in a Fedora distrobox and installs on the host. Run it on the host,
# again after each upgrade of these packages. The box can have its own home:
# nothing is shared, files are streamed in and out.
#
# Usage: fish cosmic-custom-modes.fish BOX [patch directory, default: next to this script]

set repos cosmic-comp cosmic-randr cosmic-settings
set work /opt/cosmic-custom-modes # inside the box

function die
    echo "error: $argv" >&2
    exit 1
end

if test -z "$argv[1]"
    distrobox list
    die "give the distrobox name as the first argument"
end
set -g box $argv[1]
set patches (path resolve (status dirname))
test -n "$argv[2]"; and set patches (path resolve $argv[2])

function inbox
    podman exec --user root $box $argv
end

for r in $repos
    test -f $patches/$r-custom-modes.patch
    or die "missing $patches/$r-custom-modes.patch"
end

# Entering once lets distrobox finish starting and initialising the box.
distrobox enter $box -- true; or die "cannot enter distrobox $box"

# The binaries must link against the same libraries as the host has.
set host_release (rpm -E %fedora)
set box_release (inbox rpm -E %fedora | string match -r '[0-9]+')
or die "cannot enter distrobox $box"
test "$host_release" = "$box_release"
or die "host is Fedora $host_release but $box is Fedora $box_release. Create a matching box and rerun with it:
  distrobox create -n cosmic-build -i registry.fedoraproject.org/fedora-toolbox:$host_release"

inbox dnf install -y git cargo rust clang mold nasm dnf-plugins-core; or die "could not install build tools"
inbox dnf copr enable -y ryanabx/cosmic-epoch; or die "could not enable the COPR"
inbox dnf builddep -y $repos; or die "could not install build dependencies"
inbox mkdir -p $work; or die "could not create $work"

# Build everything first, so nothing is installed if one of them fails.
for r in $repos
    set pkgver (rpm -q --qf '%{VERSION}' $r)
    set commit (string match -rg 'git(?:[0-9]{8}\.)?([0-9a-f]{7,})' -- $pkgver)
    test -n "$commit"
    or die "host $r $pkgver is not a COPR nightly (run: sudo dnf upgrade --refresh)"

    echo "== $r at $commit"
    set dir $work/$r
    inbox test -d $dir/.git
    or inbox git clone https://github.com/pop-os/$r $dir
    or die "clone failed"

    podman exec -i --user root $box tee $work/$r.patch >/dev/null <$patches/$r-custom-modes.patch
    or die "could not copy $r patch into the box"

    # This directory belongs to the script, so discarding changes is safe.
    inbox git -C $dir fetch -q origin; or die "fetch failed"
    inbox git -C $dir reset -q --hard; or die "reset failed"
    inbox git -C $dir checkout -q $commit; or die "commit $commit not found"
    inbox git -C $dir apply --3way $work/$r.patch
    or die "$r patch no longer applies; it needs updating"

    # A per-box target directory keeps builds from different releases apart.
    inbox cargo build --release --manifest-path $dir/Cargo.toml \
        --target-dir $dir/target/fc$box_release --bin $r
    or die "$r failed to build"
end

set out (mktemp -d); or die "mktemp failed"
for r in $repos
    inbox cat $work/$r/target/fc$box_release/release/$r >$out/$r
    and test -s $out/$r
    or die "could not copy $r out of the box"
end
for r in $repos
    sudo install -m755 $out/$r /usr/bin/$r; or die "could not install $r"
end
rm -rf $out

echo "Done. Reboot to start the patched compositor."
