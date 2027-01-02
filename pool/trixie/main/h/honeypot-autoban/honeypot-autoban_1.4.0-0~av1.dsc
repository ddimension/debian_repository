Format: 3.0 (quilt)
Source: honeypot-autoban
Binary: hp-sensor, hp-enforcer, hp-band, hp-rsyslog
Architecture: linux-any all
Version: 1.4.0-0~av1
Maintainer: Andre Valentin <avalentin@marcant.net>
Homepage: https://github.com/ddimension/honeypot-autoban
Standards-Version: 4.7.2
Vcs-Browser: https://github.com/ddimension/honeypot-autoban
Vcs-Git: https://github.com/ddimension/honeypot-autoban.git
Build-Depends: debhelper-compat (= 13), libcurl4-openssl-dev, pkgconf, python3
Package-List:
 hp-band deb net optional arch=all
 hp-enforcer deb net optional arch=all
 hp-rsyslog deb net optional arch=all
 hp-sensor deb net optional arch=linux-any
Checksums-Sha1:
 3133744422b54ff1e66b136503b6696c3c257ffa 44184 honeypot-autoban_1.4.0.orig.tar.xz
 1d6a423b4105dd00b4c66f5957cb696d912b47a4 2880 honeypot-autoban_1.4.0-0~av1.debian.tar.xz
Checksums-Sha256:
 91edc45deac5a0a1595b1d448363c3bd1dcc45acad587aa7a3c0462e1e933172 44184 honeypot-autoban_1.4.0.orig.tar.xz
 3d2e3edb784ca467d8d9d6ae0190c9dcf383b68f573332d3cfb45bc74970005f 2880 honeypot-autoban_1.4.0-0~av1.debian.tar.xz
Files:
 58ce0e2743747468f3c4b0e95624ea1e 44184 honeypot-autoban_1.4.0.orig.tar.xz
 53e7dc37de4fcf582de03c9ab8ffca9a 2880 honeypot-autoban_1.4.0-0~av1.debian.tar.xz
