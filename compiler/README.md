# Typed NetKAT compiler

Run from this directory with OCaml 4.14+ and Dune 3+. The build uses
ocamllex and ocamlyacc and needs no third-party OCaml libraries.

```sh
dune build
dune runtest
dune exec ./main.exe -- examples/host.tnk
dune exec ./main.exe -- --slices examples/host.tnk
echo 'packet P { tag: bits[2] } tag := 2; dup' | dune exec ./main.exe
```

The last command prints `((x0 := 1 ; x1 := 0) ; dup)`. Output is
plain untyped NetKAT on standard output. Each `xi` (for example, `x0`) names one Boolean
packet field, starting at zero in network order (most significant bit
first). With `--slices`, the same update prints as `x[0..2] := 0b10`.
The end index is exclusive. Source tests use `=`. The compiler emits
`==` for individual bits and `~` for multi-bit slices, as in `x0 == 1`
and `x[0..8] ~ 0b00000001`. Assignments use `:=` in both languages.
Diagnostics go to standard error.

## Source language

```
packet Header { tag: bits[4] _: bits[4] data: any }
packet IP { src: ip4_addr dst: ip4_addr }
let local: IP = src ~ 10.0.0.0/8 in
let route: Header =
  tag = 0x1; data as IP { local; dup; dst := 10.0.0.1 } in
route
```

This example updates bits 40 through 71. The untyped `dup` saves the
whole frame before the update. Focus changes the field names and bit
offset visible inside the braces. It emits no runtime type check.
The caller must supply enough bits and select the right payload format.

- Declare packet types before use. Separate fields with whitespace,
  commas or semicolons. An optional `in` can follow a packet declaration.
  Repeated `_` fields reserve space. Use `//` or `#` for line comments.
- `bits[n]` takes unsigned decimal, binary (`0b`) or hex (`0x`, `0X`)
  literals. Use dotted decimal for `ip4_addr` and six colon-separated
  hex bytes for `MAC_addr`. IPv4 `~` tests compare the prefix bits.
- A field may hold a previously declared packet or an `any` payload.
  Variable-width fields must come last, including nested records
  ending in `any`. Focus accepts any declared packet on `any` and
  requires the same name on a named field. This is a conservative
  interpretation of the report's subtyping premise.
- Policies use `0`, `1`, `dup`, tests (`=`), assignments (`:=`), focus
  and references to earlier typed bindings. From tightest to loosest
  the operators are postfix `*`, predicate negation `!`, sequence `;`
  and union `+`. Parentheses override precedence.
- End with a policy expression. Its input comes from a policy reference
  outside focus, or from the sole packet declaration. For direct field
  access with multiple possible packet types, pass `--type Header`.
- Bindings expand inline at each use. Large repeated compositions can
  produce large outputs. The compiler materializes literal bits in memory.

[The report's Ethernet example](examples/host.tnk) uses the final
focus syntax in place of the midterm specification's postfix cast.
