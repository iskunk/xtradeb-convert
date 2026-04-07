# pkg/flightgear/script.sh
#
# https://packages.debian.org/source/sid/flightgear#pdownload
# https://packages.debian.org/source/sid/flightgear-data#pdownload
# https://packages.debian.org/source/sid/simgear#pdownload
# https://packages.ubuntu.com/source/flightgear
# https://packages.ubuntu.com/source/flightgear-data
# https://packages.ubuntu.com/source/simgear
#

################################################################

xd_convert() {

# Too much missing to support jammy
! ubuntu_dist jammy || not_supported

case "$source_name" in
	flightgear)
	if ! ubuntu_dist noble
	then
		echo 'flightgear: embedded-library libminizip [usr/games/fgfs]' \
		> $debian/flightgear.lintian-overrides
	fi
	cat >> $debian/rules << END

# XtraDeb: Mitigate https://bugs.debian.org/1023397
execute_after_dh_install:
	rm debian/flightgear/usr/share/applications/flightgear.desktop
	rm debian/flightgear/usr/share/icons/hicolor/CMakeLists.txt
END
	# Download these packages from the main Ubuntu repo, instead of
	# our PPA, as they are very large.
	test_build_depends='flightgear-data-ai/devel flightgear-data-base/devel'
	;;

	flightgear-data)
	error 'flightgear-data package should be copied, not converted'
	;;

	simgear)
	# Skip test_emesary as it readily segfaults due to threading issues;
	# see https://gitlab.com/flightgear/simgear/-/work_items/48
	sed -ri '/^\s+dh_auto_test/ s/$/ -- ARGS+=-E ARGS+=test_emesary/' \
		$debian/rules
	;;
esac

if ubuntu_dist jammy noble resolute
then
	# Downgrade the required debhelper a bit
	sed -ri 's/^(\s+debhelper-compat) \(= 14\),/\1 (= 13),/' \
		$debian/control
fi

} # xd_convert()

################################################################

xd_check() {

for deb in "$@"
do
	include_xtradeb_ppa=

	case "./$deb" in
		*/flightgear_*) include_xtradeb_ppa=play ;;

		*/flightgear-data_* | */libsimgear-dev_*) ;;

		*) error "$deb: unrecognized FlightGear package" ;;
	esac

	default_check "$deb"
done

} # xd_check()

################################################################

# end pkg/flightgear/script.sh
