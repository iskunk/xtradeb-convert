#!/bin/bash
#
# Script to check that XtraDeb packages can be installed on a given Ubuntu
# release, verifying that all the required dependencies are available.
#

release="$1"
shift

chdist_data=${XDG_CACHE_HOME:-$HOME/.cache}/xtradeb/caninst

test -n "$UBUNTU_APT_URL"  || UBUNTU_APT_URL=https://mirror.us.leaseweb.net/ubuntu
test -n "$XTRADEB_APT_URL" || XTRADEB_APT_URL=https://ppa.launchpadcontent.net/xtradeb/@PPA@/ubuntu

dist_release=$release
destin_release=
xtradeb_ppa=

set -o pipefail

print_xtradeb_sources()
{
	local ppa="$1"
	local suite="$2"

	cat <<END
Types: deb
URIs: $(echo "$XTRADEB_APT_URL" | sed "s,@PPA@,$ppa,")
Suites: $suite
Components: main
Architectures: amd64
Signed-By:
 -----BEGIN PGP PUBLIC KEY BLOCK-----
 Version: Hockeypuck 2.1.1-10-gec3b0e7
 .
 xsFNBF+pJfEBEADmJ5l2tbdD1kDqOCPqPc1QVoDqj0qsQ4byihHacOXZCHhPXnu3
 422//21fi5PvLvb+m2IqhMxXvHMW5XwScEWdNYpD3JhMmZHsk/Oe8b214Z88+LGf
 HoCDyT3fO331vN5fmVpC6AxiszwM9HY/oXfb/VPYZ6nRPyBtU7JPqNtOMLe2RWQo
 WpYGhyCQtn44GQZccw17paQSuC4Y1lY5eb7KpPiPhU8Nm623XnydJd7LNq+MZh+A
 57SXft4oZTclWnYDDWbk0b1L9R1AND9igkI0V00aKs/sj6tVweNS+HsqoSpmwpRt
 /PSC/UZ++KNBnub0Jw2kuO54o3tzeA6sy0Q7Hbz+nFWcI+oxjVofa+TRZSR/3c3R
 ZHnk90GnhVw4lIdVzPvde/rsXhwQMjqdesmW1sM+oOF/Mh9ZUBmyypOd83j4oKyf
 eSQ7E9JEb/kPzpKOkZydnsrjGq/TWNZoaf4U7DJvZ+Y6a2MC55L7en2HuI5HNyFQ
 V2O/IuHUxoINlEuT/oCI0yNg+B8Og5L0+9HOw+YggDLASGpwao8hPOIRgixL9XCU
 Z4CTdPgQLxwAo/1TySO0WKc8rxubSXXydNi4s5iicVRbECbQurLc1Y9ssNXkB4kf
 8KEznGahO1dTEZ+XtIuyXInB3WbxN3bbV6Cs/tUkJ0KuzungEPG4LzpVWQARAQAB
 zSVMYXVuY2hwYWQgUFBBIGZvciB4dHJhZGViIFVidW50dSB0ZWFtwsGOBBMBCgA4
 FiEEUwH6T9kyRPvG9hSZgrtoUcZPaIAFAl+pJfECGwMFCwkIBwIGFQoJCAsCBBYC
 AwECHgECF4AACgkQgrtoUcZPaIBwfRAAvFV6+Ff7zN5Eti/N9XJ7O8lv8UEUUDPp
 rDLiGoSeJQaeay/JYWRg96r2XSkw3tSWeBk/EixR5onOFGK/rT+6QlB9nqug+fQI
 ZpDybTRBYHETAYStkYYDHTBhsPpKnBFilei232Z1C3cMniIGTgtYZYcM3MH92fVd
 /7SCy4tPUvLSdAmzmGQzLX+qEXJO/u3i+4Vc1dbu6GdPeEhXGwQLmlnPmdXbGipa
 +Bpd+DB7++xMJMwBoHIT+8Nh9HMguxNycCy6Iz3O29Onl0QYkMnhy6mKl5z/Pqqm
 T9V1K9YZlme11+RSGJMBj6pJkCqh60LjcBxIsN62EMASCTCyyC5syWy5vMpek2Ji
 CjJorm3+WsT8iDJgxaSakXEzfvX8QWMK56hgpAAZFpl6EQm514qEHGKvrR2enwTW
 mRziYjrOdCNk76flVom+1Gns+F21pM6toxxUH4ESE+isvQGpnTLz+hDrqZkoVupn
 CCEnobsyYcT7U9l4DgksWHJZiP7Ht+/VmC87SP0B4ATg1ysHZrpBfV/7ddoyJ+6N
 v1rr9mcSXofUZVYgIG2q0NW9hRObHunWs3gkzjpAQ+Vp6syvCV0BA2QnX1RmImqt
 drCV7If++7t19PUmEjDHzK4QpFbpPmQ0APjkzQ7SP6qQsd6Ftdlu1muhCGOBbUxE
 +2FGi8kHKqg=
 =3I/o
 -----END PGP PUBLIC KEY BLOCK-----

# TEMPORARY ADDITION FOR TESTING
Types: deb
URIs: http://ppa.launchpadcontent.net/slugcat/test-tmp/ubuntu
Suites: $suite
Components: main
Signed-By:
 -----BEGIN PGP PUBLIC KEY BLOCK-----
 Version: Hockeypuck 2.2
 .
 xsFNBGk4xiMBEADSbfJNul7irmxfs5wNuHDk7CUkm8JmK8/JxbW+djA7yer6QuQJ
 9qNAAipGLCktBnxpL1DwwYPZlwLeRPm0Xiw+O0Kp3DoP9rXKmzr7e//BV0PR5DJT
 41x0NIIZoIDLv+sCdquL+q3y3NQRnNXKJ4+dihNEwSx+L1KmGowT6gWDvPR4FYep
 V5hEsHdE0Y+Pjgb1be5foKGYZOqv/nzPqWoocybJKQtiGL9gcEqj81mSM9KvpuuB
 81qM/wELpo8WqBgpf634XVxtRiK2kiRs9h8x4VGluCqT9/ABFtjcfNnpMV7apCVJ
 xh3a3k3sOCr4HXIGVF2RD4mqERvVcDtQs6HDd/3rRHvyhLTX2AK1FIMy5XJ1YzLx
 G2IHoEuBSDzfEvbGbZnao8qSlnqqbzZopjsZcYG4JD/EEamLD3K1c9xFWDrcRm9p
 wY2XKmUKyHl+zK81sfM5i2UjfC1eC2xPi8D6psOE38BqUxmFi1NSIi9YVefkoXyR
 DFeHUJtkAAku2ibSFKtwBEzAVg/5F8FRARxQcbY1E0iX8fNLKZKPxNVZrEEyN9Ka
 uiGQVXlkYpLOvWMAgPNQoYwciB6nkb69G9IZneUTZsjCjDqFCIl1nI5MvBEmgQOL
 fgPFogGElFIj/7+h/V62S30bj+T4WllNzMT/rMY858nJIfWMVkgPilpiGwARAQAB
 zRlMYXVuY2hwYWQgUFBBIGZvciBSaXZ1bGV0wsGOBBMBCgA4FiEEw2gVKEIbmQkK
 dts39WQJeJ8MJ/0FAmk4xiMCGwMFCwkIBwIGFQoJCAsCBBYCAwECHgECF4AACgkQ
 9WQJeJ8MJ/3RGg//RCQ90Zy13EVS1qwthQ/krj5iZ8t6g4XfXrO0GYviBMjcbSfK
 XoA4r1Sh9VXLUilYsXhsT6e9ep9on7qBa8rzpIxOsvhHnUGeRFuU0SUoqRQsht/4
 4uGUmXWKw7AVGg+Soa/i/P7OV900K54HrxljIFeU943umeJNVKtLdY8RNde37ppY
 f/PKagd8da+7tcNXr1ZKdwLX957PhwwxAmQj+3UlAz+esqANMdR8M0Jlp06UL1n4
 /8HikJ3E0SpCtR6etZSsBlplKUIbWxLHYeM3ZuJWP0UlDgNHfeuYnic2I/dOD9yW
 l5g3Ewun+V8LfzAKCGRn0LywO+LlGpD8zntJsPC3DcvPw/l0kK5h3Wnk4WJJvhOs
 Ex0tThsJuXMl7GlvWExMpEQy5NJZIFF018DYu6pFXVOs7cmgw83OIhLTu7gdPGrD
 qrKrUToAHKfD0Icvs1Oy6mq5McSHz92bkULBUaZCqlt0yqCF454Ji1GP/oqJlDG2
 BxyEYt71fE8z8F8388Ug9Ov8O+hi4psf83ZVxKCbSDaqZdBGUwLZSVpvO8YUKUK6
 aIk+fGoqdX3DPRV/+BbL75f8ZNU3ag5pAB1671tHT4jJ5Ab8yJZBhPvrYHiHF/TY
 g1rUoZNZ2P8pOgiwb2wXxUeUEExiUA3dW3vBIVtuF9GJidqECT7Y+tbuk+s=
 =xUww
 -----END PGP PUBLIC KEY BLOCK-----
END
}

case "$release" in
	xtradeb-*)
	IFS=- read x xtradeb_ppa dist_release destin_release <<<$release
	case "$xtradeb_ppa" in
		aiml|apps|deps|play|test) ;;
		*) echo "error: invalid XtraDeb PPA \"$xtradeb_ppa\""; exit 1 ;;
	esac
	;;
esac

case "$dist_release" in
	-h | --help | '')
	cat <<END

usage: $0 RELEASE PACKAGE ...
       $0 xtradeb-PPA-RELEASE {PACKAGE ... | --all}
       $0 xtradeb-PPA-RELEASE-DESTRELEASE {PACKAGE ... | --all}

(DEST)RELEASE is an Ubuntu release name like "jammy", "noble", etc.
PPA is "aiml", "apps", "deps", "play", or "test"
PACKAGE is an existing package name, or a binary .deb file

Environment variables used in first-time initialization:

* ARCH: Debian architecture name to use; currently $(dpkg --print-architecture)

* UBUNTU_APT_URL: Location of your Ubuntu mirror; currently
  $UBUNTU_APT_URL

* XTRADEB_APT_URL: Location of the XtraDeb PPAs; currently
  $XTRADEB_APT_URL

END
	exit 0
	;;
esac

check_release()
{
	local rel="$1"
	case "$rel" in
		jammy | kinetic | lunar | mantic | noble | oracular) ;;
		plucky | questing | resolute | stonking) ;;
		*) echo "error: unrecognized Ubuntu release \"$rel\""; exit 1 ;;
	esac
}

check_release "$dist_release"
test -z "$destin_release" || check_release "$destin_release"

mkdir -p $chdist_data

chdist="chdist --data-dir $chdist_data"

if [ -n "$ARCH" ]
then
	chdist+=" -a $ARCH"
	release+="-$ARCH"
fi

if [ ! -d $chdist_data/$release ]
then
	$chdist create $release \
		$UBUNTU_APT_URL \
		$(test -n "$destin_release" \
			&& echo "$destin_release" \
			|| echo "$dist_release") \
		main universe restricted multiverse

	# Add the -updates suite, for broader compatibility
	(cd $chdist_data/$release/etc/apt && \
	 awk '/^deb/ && $3 !~ /-updates/ {print; $3 = $3 "-updates"} {print}' \
		sources.list > new.list && \
	 mv new.list sources.list)

	if [ -n "$xtradeb_ppa" ]
	then
		print_xtradeb_sources \
			$xtradeb_ppa \
			$dist_release \
			>$chdist_data/$release/etc/apt/sources.list.d/xtradeb-$xtradeb_ppa-$dist_release.sources
	fi

	# Give greater preference to XtraDeb packages
	cat >$chdist_data/$release/etc/apt/preferences.d/xtradeb.pref <<END
Package: *
Pin: release o=LP-PPA-xtradeb-*
Pin-Priority: 990

# TEMPORARY
Package: *
Pin: release o=LP-PPA-slugcat-*
Pin-Priority: 991
END

	# Don't need Translation-xx files
	(echo; echo 'Acquire::Languages "none";') \
		>>$chdist_data/$release/etc/apt/apt.conf

	# Don't need source packages
	perl -pi -e '/^deb-src / and s/^/#/' \
		$chdist_data/$release/etc/apt/sources.list{,.d/*.list} \
		2>/dev/null

	$chdist apt-get $release update --error-on=any || exit
fi

# Update the APT index if it's over an hour old
#
cache=$chdist_data/$release/var/cache/apt/pkgcache.bin
if ! find $cache -mmin -60 | grep -q .
then
	$chdist apt-get $release update || exit
fi

filter_apt_get_output()
{
	grep -Ev '^(Conf|Inst) ' \
	| grep -Ev '^(given|when) is deprecated at ' \
	| sed 's/but it is not going to be installed\b/.../'
}

target=${destin_release:+-t $dist_release}

if [ "_$1" = _--all ]
then
	if [ -z "$xtradeb_ppa" ]
	then
		echo 'error: --all is only supported for XtraDeb repos'
		exit 1
	fi

	failed_packages=

	for pkg in $(sed -n 's/^Package: //p' \
		$chdist_data/$release/var/lib/apt/lists/*_xtradeb_*_Packages)
	do
		echo "==== Checking $pkg ===="
		if $chdist apt-get $release -s $target install $pkg 2>&1 \
		| filter_apt_get_output
		then
			echo "Success: $pkg"
		else
			echo "FAILED: $pkg"
			failed_packages+=" $pkg"
		fi
		echo
	done

	if [ -z "$failed_packages" ]
	then
		echo 'All packages can be installed.'
		exit 0
	fi

	echo "The following package(s) cannot be installed${destin_release:+ on $destin_release}:"

	for pkg in $failed_packages
	do
		echo "  $pkg"
	done

	exit 1
fi

packages=

for pkg in "$@"
do
	# When installing local .deb files with apt-get(8),
	# a directory prefix is needed
	#
	case "$pkg" in
		/* | ./* | ../*) ;;
		*.deb | *.ddeb) pkg="./$pkg" ;;
	esac
	packages+=" $pkg"
done

echo + apt-get -s $target install $packages

$chdist apt-get $release -s $target install $packages 2>&1 \
| filter_apt_get_output \
|| exit

echo
echo 'Package can-install check successful.'

# EOF
