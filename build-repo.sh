#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")" && pwd)"
REPO_DIR="$ROOT/repo"
PKGROOT_DIR="$ROOT/pkgroots"

rm -rf "$REPO_DIR" "$PKGROOT_DIR"
mkdir -p "$REPO_DIR" "$PKGROOT_DIR"

declare -A VERSION=(
  [base]=1.0.0
  [libc-lite]=2.38-milsi1
  [libmath]=1.2.0
  [libnet]=1.4.0
  [libssl-lite]=3.2.1
  [zlib-lite]=1.3.1
  [curl-lite]=8.8.0
  [git-lite]=2.45.1
  [python-lite]=3.12.4
  [nano]=8.7.1
  [fastfetch]=2.71.0
  [sudo]=1.9.15p5
  [hello]=1.0.0
  [wget-lite]=1.21.4
  [jq-lite]=1.7.1
  [openssh-lite]=9.7p1
)

declare -A DEPENDS=(
  [base]=""
  [libc-lite]="base"
  [libmath]="base"
  [libnet]="libc-lite"
  [libssl-lite]="libc-lite libmath"
  [zlib-lite]="libc-lite"
  [curl-lite]="libnet libssl-lite zlib-lite"
  [git-lite]="curl-lite libssl-lite zlib-lite"
  [python-lite]="libc-lite libmath zlib-lite"
  [nano]="base libc-lite"
  [fastfetch]="libc-lite libmath"
  [sudo]="base libc-lite"
  [hello]="base libc-lite"
  [wget-lite]="curl-lite libssl-lite"
  [jq-lite]="libc-lite zlib-lite"
  [openssh-lite]="libssl-lite libnet zlib-lite"
)

declare -A DESC=(
  [base]="Milsi base filesystem and runtime layout"
  [libc-lite]="Minimal C standard library layer for milsi packages"
  [libmath]="Lightweight math routines used by milsi packages"
  [libnet]="Minimal networking helper library"
  [libssl-lite]="Compact TLS and crypto helper library"
  [zlib-lite]="Compact compression library"
  [curl-lite]="Command line data transfer tool with TLS support"
  [git-lite]="Distributed version control system, lightweight build"
  [python-lite]="Lightweight Python interpreter runtime"
  [nano]="Small friendly text editor"
  [fastfetch]="Fast system information tool"
  [sudo]="Execute a command as another user"
  [hello]="A friendly greeter"
  [wget-lite]="Non-interactive network downloader"
  [jq-lite]="Command-line JSON processor"
  [openssh-lite]="Lightweight SSH client and server suite"
)

declare -A URL=(
  [base]="https://github.com/MilsiOS/milsi-repo"
  [libc-lite]="https://github.com/MilsiOS/milsi-repo"
  [libmath]="https://github.com/MilsiOS/milsi-repo"
  [libnet]="https://github.com/MilsiOS/milsi-repo"
  [libssl-lite]="https://github.com/MilsiOS/milsi-repo"
  [zlib-lite]="https://github.com/MilsiOS/milsi-repo"
  [curl-lite]="https://curl.se"
  [git-lite]="https://git-scm.com"
  [python-lite]="https://www.python.org"
  [nano]="https://www.nano-editor.org"
  [fastfetch]="https://github.com/fastfetch-cli/fastfetch"
  [sudo]="https://www.sudo.ws"
  [hello]="https://www.gnu.org/software/hello/"
  [wget-lite]="https://www.gnu.org/software/wget/"
  [jq-lite]="https://jqlang.github.io/jq/"
  [openssh-lite]="https://www.openssh.com"
)

declare -A LICENSE=(
  [base]="MIT"
  [libc-lite]="LGPL-2.1-or-later"
  [libmath]="BSD-3-Clause"
  [libnet]="MIT"
  [libssl-lite]="Apache-2.0"
  [zlib-lite]="Zlib"
  [curl-lite]="curl"
  [git-lite]="GPL-2.0-only"
  [python-lite]="PSF-2.0"
  [nano]="GPL-3.0-or-later"
  [fastfetch]="MIT"
  [sudo]="ISC"
  [hello]="GPL-3.0-or-later"
  [wget-lite]="GPL-3.0-or-later"
  [jq-lite]="MIT"
  [openssh-lite]="BSD-2-Clause"
)

ORDER="base libc-lite libmath libnet libssl-lite zlib-lite curl-lite git-lite python-lite nano fastfetch sudo hello wget-lite jq-lite openssh-lite"

write_bin() {
  local dir="$1" name="$2"
  shift 2
  printf '#!/bin/sh\n' > "$dir/$name"
  cat >> "$dir/$name"
  chmod 755 "$dir/$name"
}

fake_lib() {
  local pr="$1" out="$2" tag="$3" ver="$4"
  printf 'milsi fake shared object %s %s\n' "$tag" "$ver" | gzip -9 > "$pr/usr/lib/$out"
}

build_pkg() {
  local name="$1"
  local ver="${VERSION[$name]}"
  local pr="$PKGROOT_DIR/$name"
  rm -rf "$pr"
  mkdir -p "$pr/usr/bin" "$pr/usr/lib" "$pr/usr/share/doc/$name"

  case "$name" in
    base)
      mkdir -p "$pr/etc" "$pr/usr/share/milsi"
      printf 'milsi base release %s\n' "$ver" > "$pr/etc/base-release"
      printf '/usr/bin\n/usr/lib\n' > "$pr/usr/share/milsi/layout"
      write_bin "$pr/usr/bin" "milsi-base-info" <<EOS
echo "milsi base $ver"
echo "prefix=/usr"
EOS
      ;;
    libc-lite)
      fake_lib "$pr" "libc.so.gz" "libc-lite" "$ver"
      cp "$pr/usr/lib/libc.so.gz" "$pr/usr/lib/libm.so.gz"
      cp "$pr/usr/lib/libc.so.gz" "$pr/usr/lib/libpthread.so.gz"
      write_bin "$pr/usr/bin" "libc-lite-check" <<EOS
echo "libc-lite $ver ok"
EOS
      ;;
    libmath)
      fake_lib "$pr" "libmath.so.gz" "libmath" "$ver"
      write_bin "$pr/usr/bin" "libmath-check" <<EOS
echo "libmath $ver ok"
EOS
      ;;
    libnet)
      fake_lib "$pr" "libnet.so.gz" "libnet" "$ver"
      write_bin "$pr/usr/bin" "libnet-check" <<EOS
echo "libnet $ver ok"
EOS
      ;;
    libssl-lite)
      fake_lib "$pr" "libssl.so.gz" "libssl-lite" "$ver"
      cp "$pr/usr/lib/libssl.so.gz" "$pr/usr/lib/libcrypto.so.gz"
      write_bin "$pr/usr/bin" "libssl-lite-check" <<EOS
echo "libssl-lite $ver ok"
EOS
      ;;
    zlib-lite)
      fake_lib "$pr" "libz.so.gz" "zlib-lite" "$ver"
      write_bin "$pr/usr/bin" "zlib-lite-check" <<EOS
echo "zlib-lite $ver ok"
EOS
      ;;
    curl-lite)
      write_bin "$pr/usr/bin" "curl-lite" <<EOS
if [ "\$1" = "-V" ] || [ "\$1" = "--version" ]; then
  echo "curl-lite $ver (milsi) libnet libssl-lite zlib-lite"
  exit 0
fi
echo "curl-lite: transferring \$* via libnet + libssl-lite"
EOS
      ;;
    git-lite)
      write_bin "$pr/usr/bin" "git-lite" <<EOS
case "\$1" in
  --version|version) echo "git-lite version $ver (milsi)";;
  init) echo "Initialized empty repository (git-lite $ver)";;
  clone) echo "Cloning into target using curl-lite..."; echo "done.";;
  *) echo "git-lite $ver: unknown subcommand \$1";;
esac
EOS
      ;;
    python-lite)
      write_bin "$pr/usr/bin" "python-lite" <<EOS
if [ "\$1" = "--version" ]; then echo "Python $ver (milsi-lite)"; exit 0; fi
echo "Python $ver (milsi-lite) on libc-lite/libmath/zlib-lite"
echo 'Type "help" for more information.'
EOS
      ;;
    nano)
      write_bin "$pr/usr/bin" "nano" <<EOS
echo "GNU nano $ver (milsi-lite build, depends: base libc-lite)"
echo "Usage: nano [FILE]"
EOS
      ;;
    fastfetch)
      write_bin "$pr/usr/bin" "fastfetch" <<EOS
echo "fastfetch $ver (milsi-lite build)"
echo "OS: MilsiOS"
echo "Libs: libc-lite libmath"
EOS
      ;;
    sudo)
      write_bin "$pr/usr/bin" "sudo" <<EOS
if [ \$# -eq 0 ]; then echo "usage: sudo <command>"; exit 1; fi
echo "[sudo] running: \$*"
"\$@"
EOS
      ;;
    hello)
      write_bin "$pr/usr/bin" "hello" <<EOS
echo "Hello from milsi official repo! (hello $ver, deps: base libc-lite)"
EOS
      ;;
    wget-lite)
      write_bin "$pr/usr/bin" "wget-lite" <<EOS
echo "wget-lite $ver (milsi): downloading \$1 via curl-lite stack"
EOS
      ;;
    jq-lite)
      write_bin "$pr/usr/bin" "jq-lite" <<EOS
echo '{"package":"jq-lite","version":"'$ver'"}'
EOS
      ;;
    openssh-lite)
      write_bin "$pr/usr/bin" "ssh-lite" <<EOS
echo "OpenSSH_lite $ver, libssl-lite backend, connecting to \$1"
EOS
      write_bin "$pr/usr/bin" "sshd-lite" <<EOS
echo "sshd-lite $ver listening stub (libssl-lite libnet zlib-lite)"
EOS
      ;;
  esac

  printf 'Package: %s\nVersion: %s\nDepends: %s\nLicense: %s\n' \
    "$name" "$ver" "${DEPENDS[$name]:-}" "${LICENSE[$name]}" \
    > "$pr/usr/share/doc/$name/PKGINFO"

  tar -czf "$REPO_DIR/$name-$ver.tar.gz" -C "$pr" .
}

for name in $ORDER; do
  build_pkg "$name"
done

PACKAGES_JSON=""
for name in $ORDER; do
  ver="${VERSION[$name]}"
  file="$name-$ver.tar.gz"
  sha="$(sha256sum "$REPO_DIR/$file" | awk '{print "sha256:"$1}')"
  size="$(stat -c%s "$REPO_DIR/$file")"
  depends_json="$(jq -cn --arg d "${DEPENDS[$name]}" 'if $d == "" then [] else ($d | split(" ")) end')"
  entry="$(jq -cn \
    --arg name "$name" \
    --arg version "$ver" \
    --arg description "${DESC[$name]}" \
    --arg url "${URL[$name]}" \
    --arg license "${LICENSE[$name]}" \
    --argjson depends "$depends_json" \
    --arg filename "$file" \
    --argjson size "$size" \
    --arg sha256 "$sha" \
    '{name:$name, version:$version, description:$description, url:$url, license:$license, depends:$depends, provides:"", conflicts:"", filename:$filename, size:$size, sha256:$sha256, architecture:"x86_64"}')"
  if [ -z "$PACKAGES_JSON" ]; then PACKAGES_JSON="$entry"; else PACKAGES_JSON="$PACKAGES_JSON,$entry"; fi
done

jq -n \
  --arg generated_at "$(date -u +%Y-%m-%dT%H:%M:%SZ)" \
  --argjson packages "[$PACKAGES_JSON]" \
  '{schema:"milsi-repo-index", version:1, generated_at:$generated_at, hash_algorithm:"sha256", index_sha256_selftest:"sha256:0000000000000000000000000000000000000000000000000000000000000000", packages:$packages}' \
  > "$REPO_DIR/repo.json"

selftest="$(jq -c 'del(.index_sha256_selftest)' "$REPO_DIR/repo.json" | sha256sum | awk '{print "sha256:"$1}')"
jq --arg st "$selftest" '.index_sha256_selftest = $st' "$REPO_DIR/repo.json" > "$REPO_DIR/repo.json.tmp"
mv "$REPO_DIR/repo.json.tmp" "$REPO_DIR/repo.json"

cp "$REPO_DIR/repo.json" "$ROOT/repo.json"

{
  printf '<!doctype html><html><body><pre>\n'
  ls -1 "$REPO_DIR" | grep -E '\.(tar\.gz|json)$'
  printf '</pre></body></html>\n'
} > "$REPO_DIR/index.html"

touch "$REPO_DIR/.nojekyll"

echo "Repository built into $REPO_DIR"

if [ "${MILSI_PUBLISH:-0}" = "1" ]; then
  git -C "$ROOT" add repo repo.json
  git -C "$ROOT" commit -m "Publish generated package repository index and archives" --allow-empty
  git -C "$ROOT" push origin HEAD
  echo "Published to remote"
fi
