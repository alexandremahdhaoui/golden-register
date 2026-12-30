#!/bin/sh

# Copyright 2026 Alexandre Mahdhaoui
#
# Licensed under the Apache License, Version 2.0 (the "License");
# you may not use this file except in compliance with the License.
# You may obtain a copy of the License at
#
#     http://www.apache.org/licenses/LICENSE-2.0
#
# Unless required by applicable law or agreed to in writing, software
# distributed under the License is distributed on an "AS IS" BASIS,
# WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
# See the License for the specific language governing permissions and
# limitations under the License.

set -eu

SCRIPT="$(cd "$(dirname "$0")" && pwd)/publish-members.sh"
WORK=$(mktemp -d)
trap 'rm -rf "$WORK"' EXIT

RIGHT=3db11300fd39
NEWEST_FILE=f7970bd02b3d
MEMBERS="golden-go golden-rust golden-python golden-typescript golden-configgen golden-e2e"

fail() {
    echo "test-publish-members: $1" >&2
    cat "$WORK/out" >&2
    exit 1
}

mkdir -p "$WORK/bin" "$WORK/root/golden-state/revisions"
printf '#!/bin/sh\necho "$*" >> "%s/calls"\n' "$WORK" > "$WORK/bin/forge-register"
chmod +x "$WORK/bin/forge-register"

for repo in $MEMBERS; do
    git init -q "$WORK/root/$repo"
    git -C "$WORK/root/$repo" -c user.name=t -c user.email=t@example.com -c commit.gpgsign=false commit -q --allow-empty -m first
    git -C "$WORK/root/$repo" -c user.name=t -c user.email=t@example.com -c tag.gpgsign=false tag -a -m v1.2.3 v1.2.3
done

for revision in $RIGHT $NEWEST_FILE; do
    echo '{"repos":{"golden-go":"abc"}}' > "$WORK/root/golden-state/revisions/$revision.json"
done
touch -d '2020-01-01' "$WORK/root/golden-state/revisions/$RIGHT.json"

run() {
    : > "$WORK/calls"
    PATH="$WORK/bin:$PATH" sh "$SCRIPT" "$WORK/root" > "$WORK/out" 2>&1
}

unset FORGE_CI_REVISION
! run || fail "a run without FORGE_CI_REVISION passed"
grep -q FORGE_CI_REVISION "$WORK/out" || fail "the refusal does not name FORGE_CI_REVISION"
[ ! -s "$WORK/calls" ] || fail "a refused run published a version"

export FORGE_CI_REVISION=000000000000
! run || fail "a run with a revision that has no record passed"
grep -q 000000000000 "$WORK/out" || fail "the refusal does not name the revision"
[ ! -s "$WORK/calls" ] || fail "a refused run published a version"

export FORGE_CI_REVISION=$RIGHT
run || fail "a run with the right revision failed"

for repo in $MEMBERS; do
    grep -qxF -- "publish --provenance $RIGHT --source git@github.com:alexandremahdhaoui/$repo.git internal:github.com/alexandremahdhaoui/$repo v1.2.3" "$WORK/calls" \
        || fail "$repo is not published with the revision $RIGHT"
done

echo "every version names the revision of its own run"
