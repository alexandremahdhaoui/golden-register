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

# Generated code is committed here and read by consumers straight from the
# repo, so a copy that no longer matches its source is a second source of
# truth. Nothing checked it: the release gates on a -dirty revision, but that
# revision is measured BEFORE any stage runs, so whatever a build regenerates
# is invisible to it. This is that check, at build time, with per-file blame.
#
# Build output the repo does not ignore lands here too. It is the same defect
# seen from the other side: an unignored artifact dirties every revision, so
# the pipeline mints a new one every run and the loop never settles.
#
# --force is not optional, and it is the whole reason this gate has teeth.
# forge-dev skips regeneration when the SourceChecksum it reads OUT OF THE
# GENERATED FILE still matches its inputs, so a hand-edited body keeps a
# matching header and the build walks straight past it. Without --force this
# script passes on a file somebody edited by hand, which is the case it exists
# to catch.
#
# The comparison is before-and-after and never the whole tree. A gate that
# failed on any dirty file would fail on the work in progress of whoever ran
# it, which teaches people to ignore it.

work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

git status --porcelain | sort >"$work/before"

forge build --force >/dev/null

git status --porcelain | sort >"$work/after"

comm -13 "$work/before" "$work/after" >"$work/written"

if [ -s "$work/written" ]; then
    echo "the build changed files that were committed or ignored as they were:" >&2
    cat "$work/written" >&2
    echo >&2
    echo "either the generated code does not match its source - run" >&2
    echo "'forge build --force' and commit the result - or the build writes" >&2
    echo "output this repo does not gitignore." >&2
    exit 1
fi

echo "the build changed nothing: generated code matches its source and its output is ignored"
