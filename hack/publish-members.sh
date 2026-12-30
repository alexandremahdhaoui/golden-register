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

ROOT="${1:-..}"

PROVENANCE="${FORGE_CI_REVISION:-}"
[ -n "$PROVENANCE" ] || { echo "publish-members: FORGE_CI_REVISION is not set. forge-ci sets it to the revision of the run, so start this stage with forge-ci" >&2; exit 1; }

RECORD="$ROOT/golden-state/revisions/$PROVENANCE.json"
[ -f "$RECORD" ] || { echo "publish-members: the revision $PROVENANCE has no record at $RECORD" >&2; exit 1; }

echo "publish-members: provenance $PROVENANCE"

publish() {
    repo="$1"

    version=$(git -C "$ROOT/$repo" describe --tags --abbrev=0 2>/dev/null || true)
    if [ -z "$version" ]; then
        count=$(printf %08d "$(git -C "$ROOT/$repo" rev-list --count HEAD)")
        sha=$(git -C "$ROOT/$repo" rev-parse --short=12 HEAD)
        version="v0.1.0-dev.r$count.g$sha"
    fi

    forge-register publish --provenance "$PROVENANCE" \
        --source "git@github.com:alexandremahdhaoui/$repo.git" \
        "internal:github.com/alexandremahdhaoui/$repo" "$version"
}

for repo in golden-go golden-rust golden-python golden-typescript \
    golden-configgen golden-e2e; do
    publish "$repo"
done

echo "publish-members: every member is on the internal track at $PROVENANCE"
