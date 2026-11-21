#!/bin/bash
set -ex

INSTALL="$( cd "$( dirname "${BASH_SOURCE[0]}" )"/.. && pwd )"
NAME=sqlite3
IDENTIFIER="org.sqlite.pkg.sqlite3"
VERSION=3.54.1
VERNUM=3540100
VERNAME=sqlite-src-$VERNUM
CHKSUM=926ef8d3eab93fbf6e06011901273eec076b25594a4e1cdadd50c987f4f6d64e
SRCZIPFILE=$VERNAME.zip
SRCCHKSUM=387e7f6cad4797b17848c07d453dc6606917bb356a6cfe5a3abafd38c240c71b
TARFILE=sqlite-autoconf-$VERNUM.tar.gz
URL=https://sqlite.org/2026/$TARFILE
SRCURL=https://sqlite.org/2026/$SRCZIPFILE

# Preparations.
BUILD=$INSTALL/build/$NAME
STAGING=$INSTALL/stage/$VERNAME
PKG=$INSTALL/pkg/$NAME-$VERSION.pkg

# Download.
mkdir -p $BUILD
cd $BUILD
if [ ! -r $TARFILE ]; then
    curl -LO $URL
fi

if [ ! -r $SRCZIPFILE ]; then
    curl -LO $SRCURL
fi

# Extract
rm -fr $VERNAME
echo "${CHKSUM}  ${TARFILE}" | shasum -a 256 -c -
echo "${SRCCHKSUM}  ${SRCZIPFILE}" | shasum -a 256 -c -
unzip $SRCZIPFILE
cd $VERNAME
tar xzf ../$TARFILE

# Configure.
CFLAGS="-DSQLITE_ENABLE_API_ARMOR -DSQLITE_ENABLE_COLUMN_METADATA -DSQLITE_ENABLE_DBSTAT_VTAB -DSQLITE_ENABLE_FTS3 -DSQLITE_ENABLE_FTS3_PARENTHESIS -DSQLITE_ENABLE_GEOPOLY -DSQLITE_ENABLE_MATH_FUNCTIONS -DSQLITE_ENABLE_JSON1 -DSQLITE_ENABLE_PREUPDATE_HOOK -DSQLITE_ENABLE_MEMORY_MANAGEMENT -DSQLITE_ENABLE_RTREE -DSQLITE_ENABLE_STAT4 -DSQLITE_ENABLE_UNLOCK_NOTIFY -DSQLITE_DISABLE_DIRSYNC -DSQLITE_LIKE_DOESNT_MATCH_BLOBS -DSQLITE_MAX_VARIABLE_NUMBER=250000 -DSQLITE_SECURE_DELETE -DSQLITE_USE_URI" \
        ./configure \
        --prefix=/usr/local \
        --disable-editline \
        --enable-load-extension \
        --enable-readline \
        --enable-session \
        --enable-threadsafe

# Compile and stage.
make clean
make
make srctree-check fuzztest sourcetest
rm -fr $STAGING
make install DESTDIR=$STAGING

# Package.
rm -f $PKG $INSTALL/pkg/$NAME.pkg
pkgbuild --root $STAGING --identifier "${IDENTIFIER}" --version $VERSION $PKG
ln -s $PKG $INSTALL/pkg/$NAME.pkg
