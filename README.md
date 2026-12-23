# sultanc-analyzer

The language server for [SultanC](https://github.com/sultan-language), the Arabic-first systems programming language.

`sultanc-analyzer` speaks the Language Server Protocol 3.17 over stdio. It is written in SultanC and links the compiler's own frontend, so every diagnostic, type, name and quick fix it reports is the compiler's. The server does not parse or resolve SultanC on its own: a feature the compiler cannot answer is not offered.

Arabic and English source files are equally supported. Messages, hover labels and CodeLens titles follow each document's language.

## Contents

- [Features](#features)
- [Install](#install)
- [Build from source](#build-from-source)
- [Configuration](#configuration)
- [Repository layout](#repository-layout)
- [Testing](#testing)
- [Documentation](#documentation)
- [License](#license)

## Features

| Area | What the server provides |
|---|---|
| Diagnostics | Live compiler diagnostics for open files (pull and push), check on save for unopened files, errors in imported modules surfaced at the import |
| Navigation | Hover, go to definition, declaration, type definition and implementation, references, document highlights, call and type hierarchy, document and workspace symbols, import links |
| Editing | Completion (scopes, fields, constructors, Type positions, record fields, match arms, call arguments ranked by expected Type, std auto-import), signature help, inlay hints, closing brace hints, semantic tokens |
| Refactoring | Rename (project-wide, with conflict checks), import updates when a file is renamed, compiler quick fixes, organize imports, extract function, extract variable, inline variable |
| Formatting | Document, range and on-type formatting through the compiler's formatter (`sultanc fmt`) |
| Tests and running | Run and Debug CodeLens above the program entry and each `@@test`, test discovery for test explorers |
| Projects | Supax packages through `supax metadata`, standalone folders otherwise; incremental analysis and request cancellation |

The full list of methods, with what each one returns, is in [docs/FEATURES.md](docs/FEATURES.md).

## Install

The server is part of the SultanC toolchain: it is installed next to the compiler it was built with, and both use the same standard library.

```
~/.supax/bin/sultanc              the compiler
~/.supax/bin/sultanc-analyzer     this server
~/.supax/lib/sultanc/library      the standard library
```

1. Install the compiler with Supax's installer (`tools/install.sh` in the [Supax](https://github.com/sultan-language/supax) repository). It puts `~/.supax/bin` on `PATH`.
2. Install the server from the same SultanC checkout:

   ```sh
   git clone https://github.com/sultan-language/sultanc-analyzer
   cd sultanc-analyzer
   tools/install.sh /path/to/sultanc     # the checkout the compiler was installed from
   ```

   Without an argument, `tools/install.sh` builds against the compiler sources named in `tools/compiler-source.sh` (`main` of the compiler repository). Set `SUPAX_HOME` to install somewhere other than `~/.supax`.

Editors then find it on their own: the **SultanC** VS Code extension looks in `~/.supax/bin`, other editors start `sultanc-analyzer` from `PATH` ([docs/EDITORS.md](docs/EDITORS.md)). The server finds its standard library next to itself, as the compiler does, so it runs from any working directory.

Running, checking and testing programs use the compiler: the `compilerPath` option, `$SULTANC`, `~/.supax/bin/sultanc`, then `sultanc` on `PATH`.

## Build from source

The server links the compiler's packages (`compiler/*` in its repository), so it is built against the [SultanC compiler](https://github.com/sultan-language/sultanc) sources. `Supax.toml` lists the packages it uses, by their path under `build/deps/compiler`, which the build links to those sources; the packages of the Supax index (`json`, `toml`, `uri`, `fnv`) come from the index.

Requirements:

- `git`;
- a SultanC compiler (`sultanc`) that can compile those sources: `$SULTANC`, `~/.supax/bin/sultanc` (Supax's installer), or `sultanc` on `PATH`;
- Supax: `$SUPAX`, `~/.supax/bin/supax`, or `supax` on `PATH`. A built compiler checkout holds one of each, which are used first.

```sh
tools/build.sh
```

This fetches the head of `main` into `build/deps/sultanc` (again only when `main` moved) and writes `build/deps/sultanc/build/sultanc-analyzer`. The server runs with `build/deps/sultanc` as its working directory, where the standard library it was built against is.

To build against a local compiler checkout instead (when working on the compiler and the server together):

```sh
tools/build.sh /path/to/sultanc       # writes /path/to/sultanc/build/sultanc-analyzer
```

Release archives for every supported platform, laid out as the toolchain prefix, are built with `tools/dist.sh`; the compiler cross-compiles and links each target itself. See [docs/RELEASING.md](docs/RELEASING.md).

## Configuration

Clients pass settings as `initializationOptions`:

| Option | Default | Meaning |
|---|---|---|
| `language` | `auto` | Language of messages and labels: `auto` (each document's), `ar`, `en` |
| `checkOnSave` | `true` | Run the compiler's check after each save and report unopened files |
| `checkEntries` | `[]` | Entry files for the check; empty means `src/main.sn` or `main.sn` |
| `compilerPath` | | The compiler for the check on save |
| `lensRun` | `true` | Run and Debug CodeLens above the entry and tests |
| `lensReferences` | `false` | Reference counts above declarations |
| `bidiIsolates` | `false` | Arabic hover lines read right to left (for clients that render Markdown as HTML) |
| `closingBraceHintsMinLines` | `25` | Closing brace hints after declarations this long; `0` turns them off |

Environment variables, the working directory and logging are described in [docs/CONFIGURATION.md](docs/CONFIGURATION.md).

## Repository layout

```
Supax.toml               package manifest
src/
  main.sn                entry point
  server/                JSON-RPC loop, dispatch, lifecycle
  protocol/              LSP wire types, one file per feature family
  analysis/              bridge to the compiler frontend, caches, queries, refactorings
  workspace/             open documents, positions, folders, package graph, check on save
  transport/             stdio framing, reader thread, scheduling
tests/
  integration/           JSON-RPC end-to-end tests and their fixtures
tools/
  build.sh               build against the compiler's main branch or a local checkout
  dist.sh                release archives for every platform (toolchain layout)
  compiler-source.sh     where the compiler checkout and executable come from
  install.sh             build and install into the SultanC toolchain (~/.supax)
  generate_keywords.py   regenerate src/analysis/keywords.sn
docs/                    reference documentation
```

The design is described in [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md).

## Testing

```sh
tests/run.sh                          # the server tools/build.sh built
tests/run.sh /path/to/sultanc         # the server built against a local checkout
```

The suite starts the server, drives every feature over JSON-RPC on the fixtures in `tests/integration/fixtures/`, and asserts exact replies in English and Arabic. Set `SUPAX` to a Supax executable to include the package tests. Details: [docs/TESTING.md](docs/TESTING.md).

## Documentation

| Document | Contents |
|---|---|
| [FEATURES.md](docs/FEATURES.md) | Every LSP method and extension request, and what it returns |
| [CONFIGURATION.md](docs/CONFIGURATION.md) | Options, environment variables, working directory, logging |
| [ARCHITECTURE.md](docs/ARCHITECTURE.md) | Modules, analysis sessions, caching, scheduling and cancellation |
| [EDITORS.md](docs/EDITORS.md) | Setup for Neovim, Helix, Emacs, Sublime Text and Zed |
| [TESTING.md](docs/TESTING.md) | Running and writing tests |
| [RELEASING.md](docs/RELEASING.md) | Building the per-platform archives, publishing a release |
| [COMPILER_REQUESTS.md](docs/COMPILER_REQUESTS.md) | What the server needs from the compiler |
| [CHANGELOG.md](CHANGELOG.md) | Changes by version |
| [CONTRIBUTING.md](CONTRIBUTING.md) | How to contribute |

## License

[MIT](LICENSE)
