#!/usr/bin/env bash
set -euxo pipefail

INSTALL="$( cd "$( dirname "${BASH_SOURCE[0]}" )"/.. && pwd )"
NAME=dnsmasq
IDENTIFIER="uk.org.thekelleys.${NAME}"
VERSION=2.93
VERNAME=$NAME-$VERSION
CHKSUM=cc967771abdafeb43d10db18932d6b59fd4bed2c69c22acf8cb96aff6920d55f
TARFILE=$VERNAME.tar.gz
URL=https://thekelleys.org.uk/dnsmasq/$TARFILE

# Preparations.
BUILD=$INSTALL/build/$NAME
KEYRING=$INSTALL/keyring/simon-kelley.gpg
STAGING=$INSTALL/stage/$VERNAME
PKG=$INSTALL/pkg/$VERNAME.pkg

# Download.
mkdir -p $BUILD
cd $BUILD
if [ ! -r $TARFILE ]; then
    curl -LO $URL
fi
if [ ! -r $TARFILE.asc ]; then
    curl -LO $URL.asc
fi

# Verify and extract.
rm -fr $VERNAME
echo "${CHKSUM}  ${TARFILE}" | shasum -a 256 -c -
# GnuPG 2 required to verify.
if [ -x /usr/local/bin/gpgv ] && gpgv --version | head -n1 | awk '{ print $3 }' | grep -q ^2\.; then
    # Simon Kelley <simon@thekelleys.org.uk>, GnuPG keyid: 399CE3838C3539D2B83F4EC742030367AA45158F
    gpgv -v --keyring $KEYRING $TARFILE.asc $TARFILE
else
    echo "Could not verify ${TARFILE}!" >> /dev/stderr
fi
tar xzf $TARFILE

# Configure.
cd $VERNAME

# Compile and stage.
make clean
make
rm -fr $STAGING
make install DESTDIR=$STAGING

# Package.
rm -f $PKG $INSTALL/pkg/$NAME.pkg
pkgbuild --root $STAGING --identifier "${IDENTIFIER}" --version $VERSION $PKG
ln -s $PKG $INSTALL/pkg/$NAME.pkg
