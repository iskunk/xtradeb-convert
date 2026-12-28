# pkg/llama.cpp/script.sh
#
# https://packages.debian.org/source/sid/llama.cpp
# https://packages.ubuntu.com/source/llama.cpp
#
# https://packages.debian.org/source/sid/ggml
# https://packages.ubuntu.com/source/ggml
#
# https://packages.debian.org/source/sid/ggml-cuda
# https://packages.ubuntu.com/source/ggml-cuda
#
# https://packages.debian.org/source/sid/huggingface-hub
# https://packages.ubuntu.com/source/huggingface-hub
#
# https://packages.debian.org/source/sid/python-mistral-common
# https://packages.ubuntu.com/source/python-mistral-common
#
# https://packages.debian.org/source/sid/pytorch
# https://packages.ubuntu.com/source/pytorch
#
# https://packages.debian.org/source/sid/pytorch-vision
# https://packages.ubuntu.com/source/pytorch-vision
#
# https://packages.debian.org/source/sid/tokenizers
# https://packages.ubuntu.com/source/tokenizers
#
# https://packages.debian.org/source/sid/transformers
# https://packages.ubuntu.com/source/transformers
#
# Source package dependencies:
#   llama.cpp: ggml python-mistral-common transformers
#   ggml-cuda: ggml
#   pytorch-vision: pytorch
#   tokenizers: huggingface-hub
#   transformers: huggingface-hub pytorch-vision tokenizers
#

################################################################

xd_convert() {

# Some of these packages can be built on noble, and even jammy. But in
# aggregate, resolute is the baseline.
! ubuntu_dist jammy noble \
|| test -n "$XTRADEB_NON_PRODUCTION" \
|| not_supported

case "$source_name" in

	ggml)
	# Downgrade libshaderc dependencies
	sed -ri '/^\s+libshaderc(-dev|1)/ s/2026\.[46]/2026.1/' \
		$debian/control
	# Check libggml$N package version
	grep -q libggml1 $debian/control \
	&& ! grep -q 'libggml[02]' $debian/control \
	|| error 'script needs updating'
	# Add Conflicts: to prevent old ggml backends from being installed
	sed -i '/^Replaces: libggml, libggml1-backend-cpu/ a Conflicts: libggml0' \
		$debian/control
	;;

	ggml-cuda)
	# Having the host's Nvidia/CUDA libraries mounted in a container
	# environment leads to the following build error:
	#
	#   dpkg-shlibdeps: error: no dependency information found for /usr/lib64/libcuda.so.1 (used by .../libggml-cuda.so)
	#   dpkg-shlibdeps: hint: check if the library actually comes from a package
	#
	# Add a check to guard against this at the start of the build
	sed -ri '/^\s+dh_auto_configure/ a \	test ! -e /usr/lib64/libcuda.so  # XtraDeb: Do not build with container-host CUDA libs' \
		$debian/rules
	;;

	huggingface-hub)
	if ubuntu_dist noble resolute
	then
		new_patch xtradeb-hf-click-fix.patch
	fi
	;;

	tokenizers)
	# Need proper dh-cargo support for vendoring
	sed -ri 's/^(\s+)dh-sequence-python3,/\1dh-sequence-cargo,\n\0/' \
		$debian/control
	# Use version-specific cargo/rustc packages
	sed -ri 's/^(\s+)(cargo|rustc)(,|$)/\1\2-'"$rust_version"'\3/' \
		$debian/control
	sed -i '/^export PYBUILD_NAME=/ a export PATH:=/usr/lib/rust-'"$rust_version"'/bin:$(PATH)' \
		$debian/rules
	# Remove all dependencies on Rust crate packages
	sed -ri '/^\s+librust-/ d' \
		$debian/control
	# Add vendoring framework
	cat >> $debian/rules << END
#
# Added by XtraDeb
#

# $vendor_date
VENDOR_TIMESTAMP = $vendor_timestamp
VENDOR_VERSION   = $upstream_version

VENDOR_CARGO_MANIFEST_PATH = bindings/python

include debian/xtradeb-vendor.mk

execute_after_dh_auto_configure: setup-vendor-rust
END
	cp $base_dir/pkg/_common/xtradeb-vendor.mk $debian/
	sed -i '/^Build-Depends:/ i XS-XtraDeb-Vendor-Source-Depends: dh-cargo' \
		$debian/control
	sed -i "/^directory =/ s:'.*':'vendor/cargo_registry':" \
		$debian/cargo-config.toml
	disable_patch set_version.patch
	;;

esac

# Some packages have build dependencies in the "aiml" PPA
# (this subset is repeated in the xd_check() function below)
case "$source_name" in
	ggml-cuda | llama.cpp | pytorch-vision | tokenizers | transformers)
	test_build_depends=ppa:xtradeb/aiml
	;;
esac

} # xd_convert()

################################################################

xd_check() {

case "$source_name" in
	ggml-cuda | llama.cpp | pytorch-vision | tokenizers | transformers)
	include_xtradeb_ppa=aiml
	;;
esac

default_check "$@"

} # xd_check()

################################################################

# end pkg/llama.cpp/script.sh
