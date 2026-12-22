#!/usr/bin/env bash
set -euo pipefail
checkout="$PWD"
consumer="$(mktemp -d)"
cp tests/consumer/*.bx tests/consumer/*.json "$consumer/"
cd "$consumer"
# bx-cli runs in the original BoxLang home. Only the consumer uses the fresh home.
box install id="$checkout" directory="$consumer/.boxlang/modules" --production --save=false
export BOXLANG_HOME="$consumer/.boxlang"
boxlang --bx-config boxlang.json Smoke.bx
boxlang --bx-config boxlang.json Readme.bx
boxlang --bx-config boxlang.json Settings.bx
MUSTACHE_EXPECT_CACHE_ENABLED=true MUSTACHE_EXPECT_CACHE_MAX_ENTRIES=2 \
  boxlang --bx-config cache-enabled.json Settings.bx
MUSTACHE_EXPECT_CACHE_ENABLED=false MUSTACHE_EXPECT_CACHE_MAX_ENTRIES=3 MUSTACHE_EXPECT_MAX_EXPANSION_DEPTH=1 \
  boxlang --bx-config cache-disabled.json Settings.bx
