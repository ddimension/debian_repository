Format: 3.0 (quilt)
Source: asterisk
Binary: asterisk, asterisk-modules, asterisk-dahdi, asterisk-ooh323, asterisk-mp3, asterisk-mysql, asterisk-mobile, asterisk-tests, asterisk-doc, asterisk-dev, asterisk-dev-pjproject, asterisk-config
Architecture: any all
Version: 1:22.12.0+dfsg+~cs6.17.60671434-0~av2
Maintainer: André Valentin <a.valentin@ddimension.net>
Homepage: https://www.asterisk.org/
Standards-Version: 4.7.4
Vcs-Browser: https://github.com/ddimension/asterisk-debian
Vcs-Git: https://github.com/ddimension/asterisk-debian.git
Testsuite: autopkgtest
Testsuite-Triggers: asterisk-core-sounds-en-gsm, grep, libxml2-utils
Build-Depends: debhelper-compat (= 14), autoconf, automake, binutils-dev, cmark-gfm <!nodoc>, dahdi-source, default-libmysqlclient-dev, freetds-dev, libavcodec-dev, libavdevice-dev, libbluetooth-dev [linux-any], libcap-dev [linux-any], libcodec2-dev, libcrypt-dev, libcurl4-openssl-dev, libedit-dev, libfftw3-dev, libgmime-3.0-dev, libgsm1-dev, libical-dev, libiksemel-dev, libjack-dev, libjansson-dev, libjwt-dev, libldap-dev, liblua5.1-dev, libncurses-dev, libneon27-dev, libnewt-dev, libogg-dev, libopencore-amrnb-dev, libopencore-amrwb-dev, libopenr2-dev [linux-any], libopus-dev, libopusenc-dev, libopusfile-dev, libpopt-dev, libpq-dev, libpri-dev, libradcli-dev, libreadline-dev, libresample1-dev, libsdl-image1.2-dev, libsndfile1-dev, libsnmp-dev, libspandsp-dev, libspeex-dev, libspeexdsp-dev, libsqlite3-dev, libsrtp2-dev, libss7-dev, libssl-dev, libswscale-dev, libsystemd-dev [linux-any], libtonezone-dev [linux-any], libunbound-dev, liburiparser-dev, libvo-amrwbenc-dev, libvorbis-dev, libxml2-dev, libxslt1-dev, perl <!nodoc>, portaudio19-dev, systemd-dev, unixodbc-dev, uuid-dev, zlib1g-dev
Package-List:
 asterisk deb comm optional arch=any
 asterisk-config deb comm optional arch=all
 asterisk-dahdi deb comm optional arch=linux-any
 asterisk-dev deb devel optional arch=all
 asterisk-dev-pjproject deb devel optional arch=any
 asterisk-doc deb doc optional arch=all
 asterisk-mobile deb comm optional arch=linux-any
 asterisk-modules deb libs optional arch=any
 asterisk-mp3 deb comm optional arch=any
 asterisk-mysql deb comm optional arch=any
 asterisk-ooh323 deb comm optional arch=any
 asterisk-tests deb comm optional arch=linux-any
Checksums-Sha1:
 fab723ada342f11d062f1d17e0cbbe05ce67b3b8 11276 asterisk_22.12.0+dfsg+~cs6.17.60671434.orig-Xamr.tar.xz
 3d0a0b6cd89a39935fd096e2ef6e79ba8302c8eb 22024 asterisk_22.12.0+dfsg+~cs6.17.60671434.orig-Xmp3.tar.xz
 793b7a53dfb62a56e0ac144016830a9b52e9fe75 22556 asterisk_22.12.0+dfsg+~cs6.17.60671434.orig-Xopus.tar.xz
 844df60c187c5d5f33f9de3f07036df4d8790e59 6774920 asterisk_22.12.0+dfsg+~cs6.17.60671434.orig-Xpjproject.tar.xz
 86a092c1ed676ca14bc170bd2f7a27ac1a99ca36 6278092 asterisk_22.12.0+dfsg+~cs6.17.60671434.orig.tar.xz
 62c434272261ab0b7e2c692df6b16924e2fbe561 149896 asterisk_22.12.0+dfsg+~cs6.17.60671434-0~av2.debian.tar.xz
Checksums-Sha256:
 33cdfabac457e18580c63bb4707e16a991ea3d772229d0dd37e134f494d8d70f 11276 asterisk_22.12.0+dfsg+~cs6.17.60671434.orig-Xamr.tar.xz
 a5316a4cf442be734e050d6fcd28ee23d7057d0cc546413aa75872b84e979f21 22024 asterisk_22.12.0+dfsg+~cs6.17.60671434.orig-Xmp3.tar.xz
 6bc226a2fd01f10fb6155e23be637ed212fea11be0bab2b6c16f8e47dcbc3e9b 22556 asterisk_22.12.0+dfsg+~cs6.17.60671434.orig-Xopus.tar.xz
 ea36149e75bbd78b544ec61ea72da5410a4d29c139c4027851f8b7d2127fb244 6774920 asterisk_22.12.0+dfsg+~cs6.17.60671434.orig-Xpjproject.tar.xz
 367f516fe7695eca13908d9cae6eeb014420a4ffd69110ee0cdca7e3c999df1c 6278092 asterisk_22.12.0+dfsg+~cs6.17.60671434.orig.tar.xz
 994290a4375ddfb5efd3bc64a7faf31270d78185930c684500a1ceb9c9c6b855 149896 asterisk_22.12.0+dfsg+~cs6.17.60671434-0~av2.debian.tar.xz
Files:
 fdccb2ab4cc1291b171ab4bff308252b 11276 asterisk_22.12.0+dfsg+~cs6.17.60671434.orig-Xamr.tar.xz
 5bdeadbbd8e5b6cc2f65a846e6859b7e 22024 asterisk_22.12.0+dfsg+~cs6.17.60671434.orig-Xmp3.tar.xz
 9d9968f788e7837d3f4a23f4a3ceb830 22556 asterisk_22.12.0+dfsg+~cs6.17.60671434.orig-Xopus.tar.xz
 026048b13543550c10daf9b1dbda2e4a 6774920 asterisk_22.12.0+dfsg+~cs6.17.60671434.orig-Xpjproject.tar.xz
 880cc37d4e1ad6117848b91504c635e6 6278092 asterisk_22.12.0+dfsg+~cs6.17.60671434.orig.tar.xz
 20da3959f812124d470f10bd79bb29c6 149896 asterisk_22.12.0+dfsg+~cs6.17.60671434-0~av2.debian.tar.xz
Original-Maintainer: Debian VoIP Team <pkg-voip-maintainers@lists.alioth.debian.org>
