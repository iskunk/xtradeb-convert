# pkg/rust-czkawka/script.sh
#
# https://packages.ubuntu.com/source/rust-czkawka-cli
# https://packages.ubuntu.com/source/rust-czkawka-gui
#
# https://packages.debian.org/source/sid/rust-czkawka-cli
# https://packages.debian.org/source/sid/rust-czkawka-gui
#
# Note: Do not convert rust-czkawka-core; that dependency is
# pulled in via vendoring.
#

################################################################

xd_convert() {

case "$source_name" in
	rust-czkawka-cli) pkg=cli ;;
	rust-czkawka-gui) pkg=gui ;;
	rust-czkawka-core)
	error 'do not convert rust-czkawka-core, as it is obtained via vendoring'
	;;
	*) error "unrecognized source package \"$source_name\"" ;;
esac

# Needs libheif >= 1.17 (see the libheif-sys crate)
! ubuntu_jammy || not_supported

if ubuntu_dist noble
then
	# Don't let the old cargo version spoil the fun
	sed -ri '/^\s+dh-sequence-cargo/ i \ xtradeb-build-hack-cargo-wrapper <!noxtradeb>,' \
		$debian/control
fi

# Remove all dependencies on Rust crate packages, as most of them
# will not be available in the release we are targeting
sed -ri '/^\s+librust-/ d' $debian/control

# Add back in some system libraries that are needed (normally pulled in
# as dependencies of the librust-* packages)
sed -ri \
	-e '/^\s+libstd-rust-dev,/ {' \
	-e '  a \ libdav1d-dev,' \
	-e '  a \ libgtk-4-dev, <<GUI>>' \
	-e '  a \ libheif-dev (>= 1.17),' \
	-e '  a \ libpango1.0-dev, <<GUI>>' \
	-e '  a \ zlib1g-dev,' \
	-e '  a \ pkgconf,' \
	-e '}' \
	$debian/control
if [ $pkg = gui ]
then
	sed -i 's/ *<<GUI>>$//' $debian/control
else
	sed -i '/ *<<GUI>>$/ d' $debian/control
fi

# Ubuntu provides "rustc-N.NN" packages
sed -ri \
	-e 's/ (cargo|rustc)(:native)?( \([^)]+\))?([ ,])/ \1-'"$rust_version"'\2\4/' \
	-e 's/^(\s+libstd-rust)(-dev),/\1-'"$rust_version"'\2,/' \
	$debian/control

sed -i \
	-e '1 {' \
	-e '  a \\' \
	-e '  a # XtraDeb: Use our specified version of Rust' \
	-e '  a export PATH := /usr/lib/rust-'"$rust_version"'/bin:$(PATH)' \
	-e '  a \\' \
	-e '}' \
	$debian/rules

# Enable the use of vendored Rust dependencies
cat >> $debian/rules << END

#
# Added by XtraDeb
#

# $vendor_date
VENDOR_TIMESTAMP = $vendor_timestamp
VENDOR_VERSION   = $upstream_version

get-vendor-source-hook:
# Bump down the minimum required Rust versions
	sed -ri 's/^(rust-version) = .+/\\1 = "$rust_version"  # XtraDeb/' \\
		vendor/cargo_registry/*/Cargo.toml
# Jump through dh-cargo-built-using's hoops
	sed -i \\
		-e '/fn build_avx512_assembly/ a \\    println!("dh-cargo:deb-built-using=blake3_avx512_assembly=0=/etc/debian_version");  // XtraDeb' \\
		-e '/fn build_sse2_sse41_avx2_assembly/ a \\    println!("dh-cargo:deb-built-using=blake3_sse2_sse41_avx2_assembly=0=/etc/debian_version"); // XtraDeb' \\
		vendor/cargo_registry/blake3/build.rs
	sed -i '/fn build(/ a \\    println!("dh-cargo:deb-built-using=raw=0=/etc/debian_version");  // XtraDeb' \\
		vendor/cargo_registry/libraw-rs-sys/build.rs

include debian/xtradeb-vendor.mk

execute_after_dh_auto_configure: setup-vendor-rust
END

cp $base_dir/pkg/_common/xtradeb-vendor.mk $debian/

sed -i \
	-e '/^X-Cargo-Crate-Version:/ {' \
	-e '  a XS-XtraDeb-Vendor-Source-Depends: dh-cargo' \
	-e '  a #@XS-Vendored-Sources-Rust@' \
	-e '}' \
	$debian/control

cat >> $debian/lintian-overrides << END

# XtraDeb
embedded-library libyaml [usr/bin/czkawka_$pkg]
END

##
## Patch series modifications
##

# Disable any patches that will require regenerating Cargo.lock
case "$pkg" in
	cli)
	disable_patch relax-deps.patch
	disable_patch drop-feature-libavif.patch
	new_patch xtradeb-cli-rust-version.patch
	;;

	gui)
	disable_patch relax-deps.patch
	disable_patch relax-deps-resvg.patch
	new_patch xtradeb-gui-rust-version.patch
	;;
esac

} # xd_convert()

################################################################

# end pkg/rust-czkawka/script.sh
