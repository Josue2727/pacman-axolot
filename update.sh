#!/bin/sh
# Puts one Axolot release into this pacman repository: its axolot-bin package, the package's
# signature and a signed database that lists it, as assets of this repository's "x86_64" release
# (the folder pacman's Server line points to).
#
#   update.sh <version> <work folder>
#
# Runs as root in an Arch Linux container. Needs gh (GH_TOKEN may write this repository's
# releases), repo-add, curl and gpg with the signing key (GNUPGHOME, SIGNING_KEY = its
# fingerprint). Releases that ship no Arch package (1.0.0) get one made from their Linux tarball
# by Axolot's packaging/linux/packages.sh (AXOLOT_SRC = an Axolot checkout), which runs makepkg as
# the user "builder".
set -eu

app=Josue2727/Axolot
repo=${GITHUB_REPOSITORY:?owner/name of this repository}
arch=x86_64
db=axolot
version=${1:?Axolot version (its tag)}
work=${2:?work folder}
key=${SIGNING_KEY:?fingerprint of the signing key}

fail() {
  echo "update.sh: $*" >&2
  exit 1
}

case $version in
  '' | *[!0-9A-Za-z._-]*) fail "not a version: $version" ;;
esac

mkdir -p "$work/in" "$work/out" "$work/upload"
work=$(cd "$work" && pwd)
base="https://github.com/$app/releases/download/$version"
curl -fsSL -o "$work/in/SHA256SUMS.txt" "$base/SHA256SUMS.txt"

# Downloads one file of the release into in/ and checks it against the release's SHA256SUMS.txt.
download() {
  grep -q "  $1\$" "$work/in/SHA256SUMS.txt" || fail "$1 is not in $version's SHA256SUMS.txt"
  curl -fsSL -o "$work/in/$1" "$base/$1"
  (cd "$work/in" && grep "  $1\$" SHA256SUMS.txt | sha256sum -c --quiet -)
}

# The release's own Arch package, or one made from its Linux tarball.
pkg=$(awk -v a="$arch" '$2 ~ ("^axolot-bin-.*-" a "\\.pkg\\.tar\\.zst$") { print $2; exit }' "$work/in/SHA256SUMS.txt")
if [ -n "$pkg" ]; then
  download "$pkg"
  cp "$work/in/$pkg" "$work/out/"
else
  tarball="axolot-$version-linux-$arch.tar.gz"
  download "$tarball"
  [ -f "${AXOLOT_SRC:?Axolot checkout}/packaging/linux/packages.sh" ] || fail "no packages.sh in $AXOLOT_SRC"
  chown -R builder "$work"
  su builder -c "sh '$AXOLOT_SRC/packaging/linux/packages.sh' arch '$work/in/$tarball' '$work/out'"
  pkg=$(cd "$work/out" && ls axolot-bin-*-"$arch".pkg.tar.zst)
fi
echo "package: $pkg"

# Signatures: the package's, and the database's (repo-add also checks the package's).
cd "$work/out"
gpg --batch --yes --detach-sign --no-armor --local-user "$key" "$pkg"
repo-add --verify --sign --key "$key" "$db.db.tar.gz" "$pkg"

# pacman asks for <repo>.db and <repo>.files: the real files, not repo-add's links to them.
files="$pkg $pkg.sig $db.db $db.db.sig $db.files $db.files.sig"
for f in $files; do
  cp -L "$f" "$work/upload/$f"
done

cd "$work/upload"
gh release view "$arch" -R "$repo" >/dev/null 2>&1 ||
  gh release create "$arch" -R "$repo" --target main --latest=false --title "Packages for $arch" \
    --notes "pacman downloads these files: see the README to add the repository."
old=$(gh release view "$arch" -R "$repo" --json assets --jq '.assets[].name')
# The package first, then the database that lists it, then whatever the database no longer lists.
gh release upload "$arch" -R "$repo" --clobber "$pkg" "$pkg.sig"
gh release upload "$arch" -R "$repo" --clobber "$db.db" "$db.db.sig" "$db.files" "$db.files.sig"
for a in $old; do
  case " $files " in
    *" $a "*) ;;
    *) gh release delete-asset "$arch" "$a" -R "$repo" --yes ;;
  esac
done
echo "published $pkg"
