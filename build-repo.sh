#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "$0")" && pwd)"
REPO="$ROOT/repo"
DL="$ROOT/dl"
mkdir -p "$REPO" "$DL"
rm -f "$REPO"/*.tar.gz "$REPO"/repo.json

while IFS='|' read -r name ver kind url top files post deps pre desc lic prov; do
  [ -z "${name:-}" ] && continue
  src="$DL/$(basename "${url%%\?*}")"
  pkg="$ROOT/pkgroot-$name"
  stage="$ROOT/stage-$name"
  
  if [ ! -f "$src" ]; then
    curl -fsSL "$url" -o "$src"
  fi
  
  rm -rf "$pkg" "$stage"
  mkdir -p "$stage" "$pkg/usr/bin" "$pkg/usr/lib" "$pkg/usr/share/doc/$name"
  
  case "$kind" in
    deb) dpkg-deb -x "$src" "$stage" ;;
    tar.gz|tar.xz) tar -xf "$src" -C "$stage" ;;
    raw) 
      mkdir -p "$stage/root"
      cp "$src" "$stage/root/app.bin" 
      ;;
    BUILD)
      ( cd "$stage/$top" && eval "$pre" )
      ;;
  esac
  
  base="$stage"
  if [ "$kind" = "raw" ]; then
    base="$stage/root"
  fi
  
  for spec in $files; do
    s="${spec%% *>>*}"
    d="${spec##* <<}"
    if [ "$s" = "$spec" ]; then
      s="$spec"
      d="$spec"
    fi
    
    sp="$base/${s#./}"
    if [ ! -e "$sp" ]; then
      sp="$stage/${s#./}"
    fi
    
    if [ -e "$sp" ]; then
      mkdir -p "$pkg/$(dirname "$d")"
      cp -a "$sp" "$pkg/$d"
    fi
  done
  
  printf 'Package: %s\nVersion: %s\nDepends: %s\nLicense: %s\n' "$name" "$ver" "$deps" "$lic" > "$pkg/usr/share/doc/$name/PKGINFO"
  
  tar --sort=name --mtime='UTC 2026-01-01' -czf "$REPO/$name-$ver.tar.gz" -C "$pkg" .
done < "$ROOT/packages.tsv"

PACKAGES_JSON=""
for f in $(ls "$REPO"/*.tar.gz | sort); do
  n="$(basename "$f" .tar.gz)"
  name="${n%-*}"
  ver="${n##*-}"
  sha="sha256:$(sha256sum "$f" | awk '{print $1}')"
  size="$(stat -c%s "$f")"
  
  # Извлечение метаданных из packages.tsv для соответствующего пакета
  meta=$(grep "^$name|" "$ROOT/packages.tsv" || echo "")
  if [ -n "$meta" ]; then
    desc=$(echo "$meta" | cut -d'|' -f11)
    lic=$(echo "$meta" | cut -d'|' -f12)
    deps=$(echo "$meta" | cut -d'|' -f9)
    prov=$(echo "$meta" | cut -d'|' -f13)
    url_src=$(echo "$meta" | cut -d'|' -f4)
    
    depends_arr=$(echo "$deps" | tr ' ' '\n' | jq -R . | jq -s .)
    provides_arr=$(echo "$prov" | tr ' ' '\n' | jq -R . | jq -s .)
    
    entry=$(jq -cn \
      --arg name "$name" \
      --arg version "$ver" \
      --arg description "$desc" \
      --arg url "$url_src" \
      --arg license "$lic" \
      --argjson depends "$depends_arr" \
      --argjson provides "$provides_arr" \
      --arg filename "$name-$ver.tar.gz" \
      --arg size "$size" \
      --arg sha256 "$sha" \
      '{name:$name,version:$version,description:$description,url:$url,license:$license,depends:$depends,provides:$provides,conflicts:[],filename:$filename,size:($size|tonumber),sha256:$sha256,architecture:"x86_64"}')
      
    PACKAGES_JSON+="[$entry],"
  fi
done

if [ -n "$PACKAGES_JSON" ]; then
  jq -n --argjson pk "[${PACKAGES_JSON%,}]" \
    '{schema:"milsi-repo-index",version:1,generated_at:(now|todate),hash_algorithm:"sha256",index_sha256_selftest:"sha256:0000000000000000000000000000000000000000000000000000000000000000",packages:$pk}' \
    > "$REPO/repo.json"
  
  st="sha256:$(jq -c 'del(.index_sha256_selftest)' "$REPO/repo.json" | sha256sum | awk '{print $1}')"
  jq --arg st "$st" '.index_sha256_selftest=$st' "$REPO/repo.json" > "$REPO/repo.json.t" && mv "$REPO/repo.json.t" "$REPO/repo.json"
fi

touch "$REPO/.nojekyll"

if [ "${MILSI_PUBLISH:-0}" = 1 ]; then
  git add repo
  git commit -m "Publish real upstream package repository"
  git push origin HEAD
fi
