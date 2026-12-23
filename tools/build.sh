#!/bin/sh
# Build sultanc-analyzer.
#
#   tools/build.sh                   the compiler sources tools/compiler-source.sh
#                                    names, fetched into build/deps/sultanc
#                                    -> build/deps/sultanc/build/sultanc-analyzer
#   tools/build.sh /path/to/sultanc  a local compiler checkout
#                                    -> /path/to/sultanc/build/sultanc-analyzer
#
# The server is written into the checkout's build/ so it runs next to the
# library/ it was built against. Where the checkout, the compiler and Supax
# come from: tools/compiler-source.sh.
set -eu
here=$(cd "$(dirname "$0")/.." && pwd)
. "$here/tools/compiler-source.sh"
check_layout
checkout=$(compiler_checkout "${1:-}")
compiler=$(compiler_executable "$checkout")
graph=$(package_graph "$checkout")
# A copy left by an earlier version of this script.
[ -f "$checkout/sultanc_analyzer/main.sn" ] && [ -d "$checkout/sultanc_analyzer/protocol" ] && rm -rf "$checkout/sultanc_analyzer"
echo "compiler: $compiler" >&2
cd "$here"
export SULTANC_STD="$checkout/library"
"$compiler" check --package-graph="$graph" src/main.sn
mkdir -p "$checkout/build"
"$compiler" --package-graph="$graph" src/main.sn -o "$checkout/build/sultanc-analyzer"
echo "built $checkout/build/sultanc-analyzer"
