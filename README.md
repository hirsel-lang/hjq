# hjq

A genuine `jq` filter engine and CLI written in pure Hirsel — no `jq` subprocesses, no FFI, and `child processes: none` enforced by Hirsel's capability policy.

## Build

```sh
hirsel build . --release --grant Stdin --grant Stdout --grant Stderr --dir . -o target/bin/hjq
```

Or via the `Makefile`:

```sh
make build
```

Run the native unit tests:

```sh
hirsel test --all .
```

## CLI Usage

```sh
hjq [options] [--] FILTER [file...]
```

### Supported Flags

- Output formatting: `-c` / `--compact-output`, `-r` / `--raw-output`, `-j` / `--join-output`, `-0` / `--raw-output0`, `-a` / `--ascii-output`, `-S` / `--sort-keys`, `-M` / `--monochrome-output`, `-C` / `--color-output`, `--tab`, `--indent N`
- Input modes: `-n` / `--null-input`, `-s` / `--slurp`, `-R` / `--raw-input`
- Exit status: `-e` / `--exit-status`
- Filter & variables: `-f FILE` / `--from-file FILE`, `-L DIR` (accepted; module imports fail explicitly with exit 3), `--arg NAME VALUE`, `--argjson NAME JSON`, `--rawfile NAME FILE`, `--slurpfile NAME FILE`, `--` (end of options, supporting negative filter literals like `-c -- -1`), combined short flags (e.g. `-cn`, `-sRr`), and positional file operands (or `-` for stdin) streamed in O(1) memory without slurping.

### Exit Codes

- `0`: success
- `1`: `-e` and last output was `false` or `null`
- `2`: CLI argument or file-open error
- `3`: filter compile/syntax/import error
- `4`: `-e` and no values were emitted
- `5`: JSON parse or runtime evaluation error (or custom `halt_error(N)` code)

The CLI and the `input` and `inputs` filters share one lazy cursor over files and stdin. `-n` starts with null and leaves the first record available to an explicit pull. At EOF, `inputs` produces no more values and `input` raises the catchable error `"break"`.

## Reusable Library API (`hjq`)

The `hjq` library module can be imported by other Hirsel packages:

- `hjq.compile(filter: String) -> Result[Program, CompileError]`
- `hjq.parse_json(text: String) -> Result[Value, String]`
- `hjq.parse_json_stream(text: String) -> Result[List[Value], String]`
- `hjq.eval(prog: Program, input: Value) -> Result[List[Value], EvalError]`
- `hjq.eval_with_vars(prog: Program, input: Value, vars: List[(String, Value)]) -> Result[List[Value], EvalError]`
- `hjq.eval_stream(prog: Program, input: Value, vars: List[(String, Value)], emit: scoped fn(take v: Value) -> Result[Flow, EvalError]) -> Result[Flow, EvalError]`
- `hjq.eval_json(filter: String, json_input: String) -> Result[List[String], String]`

Evaluation functions carry Hirsel’s `waits` effect. The convenience functions above use an empty input cursor. For explicit pulls, set `eval_state_new().cursor` on a mutable state with `command_input` and use `eval_expr` or `eval_expr_owned`.

## Architecture

- `value.hirsel`: JSON `Value` representation with order-preserving objects (values beside a key list shared between objects of the same shape, with a `Map` index above 24 keys), `jq` equality/ordering/containment, and arithmetic/merge semantics.
- `json_io.hirsel`: Streaming byte-level JSON framer (`find_next_json_value`), RFC 8259 parser with UTF-16 surrogate pairs and `jq` `NaN`/`Infinity` extensions, and compact/pretty/sorted/ASCII encoder.
- `lexer.hirsel`, `ast.hirsel`, `parser.hirsel`: Arena-indexed lexer and recursive-descent parser with nested `"\(...)"` interpolation, flat sequential `def` lists, destructuring `?//`, and compile-time call validation.
- `eval.hirsel`, `paths.hirsel`: Streaming callback evaluator with lexical scope frames, `label`/`break`, `try`/`catch`, `reduce`/`foreach`, `path`/`getpath`/`setpath`/`delpaths`, and full update/assignment operators (`=`, `|=`, `+=`, `-=`, `*=`, `/=`, `%=`, `//=`).
- `builtins.hirsel`, `builtins_ext.hirsel`, `format.hirsel`, `regex.hirsel`: Core/collection/stream/math/UTC-datetime builtins, `@text`/`@json`/`@html`/`@uri`/`@urid`/`@csv`/`@tsv`/`@sh`/`@base64`/`@base64d` formatters, and a pure-Hirsel backtracking regex engine (`test`, `match`, `capture`, `scan`, `splits`, `split/2`, `sub`, `gsub`).

## Current Limitations

- **Module imports (`import` / `include`)**: `-L DIR` is accepted on the CLI, but `import`/`include` statements explicitly fail with a compile error (exit 3).
- **Arbitrary-precision decimals (`decnum`)**: literal comparisons and formatting preserve decimal precision. Arithmetic and comparisons involving a computed number use IEEE 754 `f64`.
- **Environment & locale**: `$ENV` / `env` return `{}` (no ambient environment capability); `localtime`/`strflocaltime` operate in UTC; `strptime/1` is not yet implemented.
- **Regex**: pure-Hirsel backtracking engine covers common PCRE/Oniguruma features (groups, named groups, character classes, quantifiers, anchors, flags `gimspnx`), but does not implement backreferences, lookbehind, or Unicode property escapes (`\p{...}`).
- **File operand scope**: when built with `--dir .`, positional file operands resolve relative to the working directory at startup.
