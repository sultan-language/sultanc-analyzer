# Shared by tools/build.sh, tools/dist.sh and tools/install.sh (sourced, POSIX sh).
#
# The server links the compiler's packages, so it is built against a SultanC
# compiler checkout: its `compiler/` (the packages Supax.toml names) and
# `library/` (the standard library the server ships with). The checkout is
#
#   - the one given on the command line, or
#   - compiler_ref of compiler_repository (below), fetched into
#     build/deps/sultanc.
#
# Either way its compiler/ is linked as build/deps/compiler, the path of the
# compiler's packages in Supax.toml.
#
# The compiler that builds the server is the first of: <checkout>/build/sultanc,
# $SULTANC, ~/.supax/bin/sultanc (Supax's installer), `sultanc` on PATH. It
# must be able to compile that checkout's sources: the same revision, or one
# close to it.
#
# The Supax that resolves the packages is the first of: $SUPAX,
# <checkout>/build/packages/supax (the one the compiler's own build uses),
# ~/.supax/bin/supax, `supax` on PATH.

# The compiler sources the server is built against. The ref is a branch, a tag
# or a full commit; `main` is where the tooling API the server uses lands first.
compiler_repository=https://github.com/sultan-language/sultanc
compiler_ref=main

# Prints the checkout directory: $1 when given, else compiler_ref of
# compiler_repository, fetched into build/deps/sultanc. A branch is fetched
# again when its head moved; offline, the last fetched commit is used.
compiler_checkout() {
    if [ -n "${1:-}" ]; then
        dir=$(cd "$1" && pwd)
        source=$dir
    else
        dir="$here/build/deps/sultanc"
        have=$(git -C "$dir" rev-parse HEAD 2>/dev/null || true)
        rev=$(printf '%s\n' "$compiler_ref" | grep -E '^[0-9a-f]{40}$' || true)
        if [ -z "$rev" ]; then
            rev=$(git ls-remote "$compiler_repository" "refs/tags/$compiler_ref^{}" "refs/tags/$compiler_ref" "refs/heads/$compiler_ref" 2>/dev/null | head -n 1 | cut -f 1)
            if [ -z "$rev" ]; then
                [ -n "$have" ] || { echo "cannot reach $compiler_repository for $compiler_ref" >&2; exit 1; }
                echo "cannot reach $compiler_repository; using the fetched $have" >&2
                rev=$have
            fi
        fi
        if [ "$have" != "$rev" ]; then
            echo "fetching $compiler_repository at $rev into build/deps/sultanc" >&2
            rm -rf "$dir"
            mkdir -p "$dir"
            git -C "$dir" init -q
            git -C "$dir" fetch -q --depth 1 "$compiler_repository" "$rev"
            git -C "$dir" -c advice.detachedHead=false checkout -q FETCH_HEAD
        fi
        source="$compiler_repository $rev"
    fi
    [ -f "$dir/compiler/sultanc_interface/Supax.toml" ] && [ -d "$dir/library/std" ] || {
        echo "$source has no compiler/sultanc_interface/Supax.toml or library/std" >&2
        exit 1
    }
    echo "compiler sources: $source" >&2
    printf '%s\n' "$dir"
}

# Prints the first of the given paths that is an executable file, else the
# command $1 on PATH; fails when there is none.
first_executable() {
    command_name=$1
    shift
    for candidate in "$@"; do
        if [ -n "$candidate" ] && [ -f "$candidate" ] && [ -x "$candidate" ]; then
            printf '%s\n' "$candidate"
            return
        fi
    done
    command -v "$command_name" 2>/dev/null
}

# Prints the compiler for the checkout $1.
compiler_executable() {
    first_executable sultanc "$1/build/sultanc" "${SULTANC:-}" "$HOME/.supax/bin/sultanc" || {
        echo "no SultanC compiler: build $1 (./build.sh), set SULTANC, or install it with Supax" >&2
        exit 1
    }
}

# Links the checkout $1's compiler/ as build/deps/compiler, resolves the
# packages of Supax.toml and prints the package graph for
# `sultanc --package-graph`.
package_graph() {
    supax=$(first_executable supax "${SUPAX:-}" "$1/build/packages/supax" "$HOME/.supax/bin/supax") || {
        echo "no Supax: build $1 (./build.sh), set SUPAX, or install it" >&2
        exit 1
    }
    mkdir -p "$here/build/deps"
    rm -rf "$here/build/deps/compiler"
    ln -s "$1/compiler" "$here/build/deps/compiler"
    (cd "$here" && "$supax" metadata --output=build/package-graph.toml) >&2 || exit 1
    printf '%s\n' "$here/build/package-graph.toml"
}

# Stops when files of the old sultanc-lsp layout are still here (copied over by
# unpacking a new version onto an old folder): main.sn and the module folders
# moved into src/, so the old copies import `sultanc_lsp.…`, which no longer
# exists.
check_layout() {
    stale=
    for old in main.sn analysis protocol server transport workspace tests/lsp_integration.py tests/fixtures \
            tools/sultanc-lsp-editor.sh tools/update-compiler.sh tools/sultanc-analyzer-editor.sh; do
        [ -e "$here/$old" ] && stale="$stale $old"
    done
    if [ -n "$stale" ]; then
        echo "files from the old sultanc-lsp layout (sources are in src/ now):$stale" >&2
        echo "remove them: (cd $here && rm -rf$stale)" >&2
        exit 1
    fi
}
