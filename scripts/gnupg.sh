#!/bin/bash
set -euxo pipefail

INSTALL="$( cd "$( dirname "${BASH_SOURCE[0]}" )"/.. && pwd )"
NAME=gnupg
IDENTIFIER="org.gnupg.pkg.${NAME}"
VERSION=2.5.24
VERNAME=$NAME-$VERSION
CHKSUM=bf149d01a2b9fcc0e4589b8ae8697d3d5c557ea48ed95a3fa55dd3b1187e6039
TARFILE=$VERNAME.tar.bz2
URL=https://gnupg.org/ftp/gcrypt/gnupg/$TARFILE

# Preparations.
BUILD=$INSTALL/build/$NAME
KEYRING=$INSTALL/keyring/$NAME.gpg
STAGING=$INSTALL/stage/$VERNAME
PKG=$INSTALL/pkg/$VERNAME.pkg

# Check prereqs.
test -r /usr/local/lib/libgettextlib.dylib || (echo "gettext required to be installed" && exit 1)
test -r /usr/local/lib/libassuan.dylib || (echo "libassuan required to be installed" && exit 1)
test -r /usr/local/lib/libgcrypt.dylib || (echo "libgcrypt required to be installed" && exit 1)
test -r /usr/local/lib/libgpg-error.dylib || (echo "libgpg-error required to be installed" && exit 1)
test -r /usr/local/lib/libgnutls.dylib || (echo "gnutls required to be installed" && exit 1)
test -r /usr/local/lib/libksba.dylib || (echo "libksba required to be installed" && exit 1)
test -r /usr/local/lib/libreadline.dylib || (echo "readline package is required" && exit 1)
test -r /usr/local/lib/libusb-1.0.dylib || (echo "libusb required to be installed" && exit 1)
test -x /usr/local/bin/pinentry || (echo "pinentry required to be installed" && exit 1)
test -r /usr/local/lib/libnpth.dylib || (echo "npth required to be installed" && exit 1)

# Download.
mkdir -p $BUILD
cd $BUILD
if [ ! -r $TARFILE ]; then
    curl -LO $URL
fi
if [ ! -r $TARFILE.sig ]; then
    curl -LO $URL.sig
fi

# Verify and extract.
rm -fr $VERNAME
echo "${CHKSUM}  ${TARFILE}" | shasum -a 256 -c -
# GnuPG 2 required to verify.
if [ -x /usr/local/bin/gpgv ] && gpgv --version | head -n1 | awk '{ print $3 }' | grep -q ^2\.; then
    # Werner Koch (dist signing 2020), GnuPG keyid: 6DAA6E64A76D2840571B4902528897B826403AD
    # Niibe Yutaka (GnuPG Release Key), GnuPG keyid: AC8E115BF73E2D8D47FA9908E98E9B2D19C6C8BD
    gpgv -v --keyring $KEYRING $TARFILE.sig $TARFILE
fi
tar xjf $TARFILE

# Add FreePG (https://freepg.org) patches:
#  https://gitlab.com/freepg/gnupg/-/tree/main/master-freepg
FREEPG_PATCHES=(
    0002-gpg-accept-subkeys-with-a-good-revocation-but-no-sel.patch
    0003-gpg-allow-import-of-previously-known-keys-even-witho.patch
    0004-tests-add-test-cases-for-import-without-uid.patch
    0005-gpg-drop-import-clean-from-default-keyserver-import-.patch
    0008-avoid-systemd-deprecation-warning.patch
    0009-Add-systemd-support-for-keyboxd.patch
    0010-Ship-sample-systemd-unit-files.patch
    0011-el-gamal-default-to-3072-bits.patch
    0012-gpg-default-digest-algorithm-SHA512.patch
    0013-gpg-Prefer-SHA-512-and-SHA-384-in-personal-digest.patch
    0018-Avoid-simple-memory-dumps-via-ptrace.patch
    0019-Disallow-compressed-signatures-and-certificates.patch
    0020-ssh-agent-emulation-under-systemd-inject-SSH_AUTH_SO.patch
    0022-gpg-emit-RSA-pubkey-algorithm-when-in-compatibility-.patch
    0023-gpg-Reintroduce-openpgp-as-distinct-from-rfc4880.patch
    0024-gpg-Emit-LibrePGP-material-only-in-compliance-gnupg.patch
    0025-gpg-gpgconf-list-report-actual-compliance-mode.patch
    0026-gpg-Default-to-compliance-openpgp.patch
    0027-gpg-Fix-newlines-in-Cleartext-Signature-Framework-CS.patch
    0028-Revert-Remove-the-default-keyserver.patch
    0029-Add-keyboxd-systemd-support.patch
    0033-Support-large-RSA-keygen-in-non-batch-mode.patch
    0034-gpg-Verify-Text-mode-Signatures-over-binary-Literal-.patch
    0037-fix-up-version-reporting.patch
    0040-Add-missing-test-files-to-EXTRA_DIST.patch
    0041-skip-trust-packets-during-import-restore.patch
    0042-compat-ignore-truncated-line.patch
    0043-fail-on-unprintable-armor-headers.patch
)
for patch in ${FREEPG_PATCHES[@]}; do
    patch -d ${VERNAME} -p1 < ${patch}
done

# Configure.
cd $VERNAME
./configure \
    --disable-debug \
    --disable-dependency-tracking \
    --disable-silent-rules \
    --enable-all-tests \
    --enable-large-secmem \
    --with-pinentry-pgm=/usr/local/bin/pinentry

# Compile and stage.
make clean
make
make check
rm -fr $STAGING
make install DESTDIR=$STAGING

# Package.
rm -f $PKG $INSTALL/pkg/$NAME.pkg
pkgbuild --root $STAGING --identifier "${IDENTIFIER}" --version $VERSION $PKG
ln -s $PKG $INSTALL/pkg/$NAME.pkg
