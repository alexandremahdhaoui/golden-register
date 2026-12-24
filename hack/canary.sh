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

# The canary: sync the playground workspace against the candidate index -
# this checkout, as it stands, tags not required - and run a consumer gate.
# Red here means the candidate never publishes: the stage does not advance,
# nothing mints, no tag appears, and consumers never see the state.
#
# The POC gate is golden-go's unit stage: fast, and it exercises a
# register-resolved dependency. The full bar is every workspace gate plus
# golden-e2e's 16/16 matrix; run that where minutes are cheap.

ROOT="${1:-..}"

cd "$ROOT"
# --register-head: the workspace pins a published register tag, and the
# canary exists to test what that pin would hide - the candidate checkout.
forge-factory sync --config forge-factory.yaml --register-head
cd golden-go
forge test run unit
