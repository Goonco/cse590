#import "./settings.typ": *

#h1[Abstract Syntax]

#h2[Core Syntax]

The abstract syntax of #lang is defined as follows:

#block(breakable: true)[
  #let tag(name) = raw("(" + name + ")")
  #let bar = ([], [], $|$)

  #grid(
    columns: (auto, auto, auto, auto, auto),
    column-gutter: (1em, 0.6em, 0.4em, 1.2em),
    rows: 1.2em,
    row-gutter: 0.2em,
    align: (left, left, center, left, left),

    [*Expressions*], $bb(E) ∋ e$, $colon.double.eq$,
    $x$, tag("EVar"),
    ..bar, $text("packet") x thick r text("in") e$, tag("EPacket"),
    ..bar, $text("let") x : tau = rho text("in") e$, tag("ELet"),

    grid.cell(colspan: 5)[#v(0.3em)],

    [*Field Types*], $bb(B) ∋ beta$, $colon.double.eq$,
    $op("Bit")(n)$, tag("BBit"),
    ..bar, $op("IPv4")$, tag("BIPv4"),

    grid.cell(colspan: 5)[#v(0.3em)],

    [*Packet Types*], $bb(T) ∋ tau$, $colon.double.eq$,
    $x$, tag("TName"),
    ..bar, $x lr(⟨ tau ⟩)$, tag("TApp"),

    grid.cell(colspan: 5)[#v(0.3em)],

    [*Records*], $bb(R) ∋ r$, $colon.double.eq$,
    $lr(\{x_1 : beta_1, dots.h, x_k : beta_k\})$, tag("RRecord"),

    grid.cell(colspan: 5)[#v(0.3em)],

    [*Policies*], $bb(P) ∋ rho$, $colon.double.eq$,
    $0$, tag("PDrop"),
    ..bar, $1$, tag("PId"),
    ..bar, $x$, tag("PVar"),
    ..bar, $x = v$, tag("PTest"),
    ..bar, $x := v$, tag("PAssign"),
    ..bar, $text("dup")$, tag("PDup"),
    ..bar, $!rho$, tag("PNeg"),
    ..bar, $rho_1 ; rho_2$, tag("PSeq"),
    ..bar, $rho_1 + rho_2$, tag("PUnion"),
    ..bar, $rho^*$, tag("PStar"),
    ..bar, $rho text("as") tau$, tag("PAs"),

    grid.cell(colspan: 5)[#v(0.3em)],

    [*Identifiers*], $x$, $in$,
    $bb(X)$, tag("Identifier"),

    [*Bit Widths*], $n$, $in$,
    $bb(Z)_(> 0)$, tag("BitWidth"),

    [*Field Values*], $v$, $in$,
    $bb(V) = lr(\{0, 1\})^+$, tag("BitString"),
  )
]

A record stores at least one field and preserves declaration order.

#h2[Literal Desugaring]

Each field literal is converted to a nonempty bit string. Decimal, binary, and hexadecimal literals are interpreted in bases 10, 2, and 16, respectively.

For a dotted IPv4 literal `a.b.c.d`, each octet must be between 0 and 255, inclusive. Its numeric value is $256^3 a + 256^2 b + 256 c + d$.

The resulting numeric value is written in binary without leading zeros. Zero is represented by the single bit `0`.
