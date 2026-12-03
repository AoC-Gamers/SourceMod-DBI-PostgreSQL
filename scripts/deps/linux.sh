#!/usr/bin/env bash
set -euo pipefail
mkdir -p .deps
checkout() {
    local repo=$2 commit=$3 dir=.deps/$1
    if [[ ! -d "$dir/.git" ]]; then git init -q "$dir"; fi
    if ! git -C "$dir" cat-file -e "$commit^{commit}" 2>/dev/null; then
        git -C "$dir" fetch -q --depth=1 "https://github.com/alliedmodders/$repo.git" "$commit"
    fi
    git -C "$dir" checkout --quiet --detach "$commit"
    test -z "$(git -C "$dir" status --porcelain --untracked-files=no)"
}
checkout sm sourcemod fa56d42535171c3298cdb119fb95502a7076d7cc
checkout sp sourcepawn 11b22edb634b9764d19fd28699e03289cfd18520
checkout amtl amtl 2d3b1a3378a3728637f26660c9ffc2df3189cf62
checkout mm metamod-source a78d0292e9682f2821ae6fea95760f83260f0e9b
archive=.deps/postgresql-15.20.tar.bz2
if [[ ! -f "$archive" ]]; then
    curl --fail --location --retry 3 "https://ftp.postgresql.org/pub/source/v15.20/postgresql-15.20.tar.bz2" -o "$archive.tmp"
    mv "$archive.tmp" "$archive"
fi
echo "30e65cbbb771a39b553ed2df7e65622e65647aed55dbc19bd0fe853ff0a08442  $archive" | sha256sum -c -
