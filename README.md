# polyglot

A polyglot injection payload composer in Perl. polyglot carries a curated corpus of
attack payloads across seven injection contexts, composes single strings that hold
fragments from several contexts at once, applies deterministic obfuscation chains for
filter testing, and verifies the structural sanity of any payload before it is sent.

Written in pure Perl with no third-party modules.

## Features

- Seven injection contexts with curated payload corpora: SQL, cross-site scripting,
  server-side template injection, XML external entities, NoSQL, LDAP filters and
  command injection.
- Five SQL dialects with dialect-aware syntax: MySQL, PostgreSQL, MSSQL, SQLite and
  Oracle, including tautologies, union probes, version probes and stacked time-based
  delays where the dialect allows them.
- Cross-context composition that joins a canonical payload from every chosen context,
  strips line comments that would swallow the rest of the string, and uses a glue that
  survives the contexts in play.
- A dialect matrix that renders the composed payload once per SQL dialect.
- Eight obfuscation chains: URL, double URL, HTML entity, unicode escape, case
  mangling, space substitution, quote swapping and backslash escaping.
- Deterministic mutation driven by a linear congruential generator, so the same
  payload, level and seed always produce the same variants.
- Structural checks for unclosed block comments, unbalanced template braces, unbalanced
  DOCTYPE brackets and unbalanced parentheses, with LDAP and NoSQL contexts exempted
  where unbalanced filters are expected.
- Human-readable and JSON output throughout.

## Install

Requires Perl 5.14 or newer. No modules beyond the core are needed.

```bash
git clone https://github.com/fecailabs/polyglot && cd polyglot
bin/polyglot -h
```

## Usage

List the contexts and SQL dialects:

```bash
bin/polyglot contexts
bin/polyglot dialects
```

Show the SQL corpus for one dialect:

```bash
bin/polyglot fragments -c sql -d postgres
```

Compose one payload holding SQL, XSS and SSTI fragments:

```bash
bin/polyglot build -c sql,xss,ssti -d mssql
```

Render the composition for every dialect at once:

```bash
bin/polyglot build -c sql,xss --matrix
```

Produce obfuscated variants of a payload for filter testing:

```bash
bin/polyglot mutate -p "1' OR '1'='1" -l 2 --seed 7
```

Verify a payload is structurally sound before sending it:

```bash
bin/polyglot check -p "'; WAITFOR DELAY '0:0:5'-- " -c sql
```

Emit JSON for tooling:

```bash
bin/polyglot build -c sql,xss --json
```

### Commands

| Command | Description |
| --- | --- |
| `contexts` | List the injection contexts |
| `dialects` | List the SQL dialects |
| `fragments` | Show the payload corpus for one context |
| `build` | Compose a cross-context payload |
| `mutate` | Apply obfuscation chains to a payload |
| `check` | Verify structural sanity of a payload |

### Options

| Flag | Description |
| --- | --- |
| `-c` | Comma-separated contexts (default `sql,xss` for build) |
| `-d` | SQL dialect (default `mysql`) |
| `-p` | Payload string |
| `-f` | Read the payload from a file |
| `-l` | Mutation depth 1-3 (default 1) |
| `--seed` | Deterministic mutation seed (default 1) |
| `--matrix` | In build, render one result per SQL dialect |
| `--json` | Write results as JSON |

## Output

`build` prints one line per dialect with the composed payload, where the canonical
fragment of each context is joined so that no fragment swallows the next. `mutate`
prints numbered variants; the set is fully reproducible from the payload, level and
seed. `check` prints `ok` or one problem per line and exits non-zero when a problem
was found.

Composed strings are starting points for review, not fire-and-forget: cross-context
payloads trade exactness in every language for reach across several, so confirm each
composition in a lab before use.

## Scope

polyglot is for authorised security testing and research. Only use it against systems
you own or are explicitly permitted to assess.

## License

MIT, see [LICENSE](LICENSE).
