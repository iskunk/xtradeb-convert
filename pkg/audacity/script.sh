# pkg/audacity/script.sh
#
# https://packages.debian.org/source/sid/audacity#pdownload
# https://packages.ubuntu.com/source/audacity
#

################################################################

xd_convert() {

# Needs Qt6
! ubuntu_dist jammy || not_supported

if ubuntu_dist noble resolute
then
	# Downgrade the required debhelper a bit
	sed -ri 's/^(\s+debhelper-compat) \(= 14\),/\1 (= 13),/' \
		$debian/control
fi

if ubuntu_dist noble
then
	# Not available
	sed -ri '/^\s+libvst3sdk-dev,/ d' \
		$debian/control
fi

##
## Patch series modifications
##

if ubuntu_dist noble
then
	new_patch 2001_xtradeb_qt6-downgrade.patch
fi

} # xd_convert()

################################################################

# end pkg/audacity/script.sh
