#import "../specification/settings.typ": *

#let wf = math.op(math.upright(math.sans("WF")))
#let test = math.op(math.upright(math.sans("Test")))
#let resolve = math.op(math.upright(math.sans("resolve")))
#let fields = math.op(math.upright(math.sans("fields")))
#let lookup = math.op(math.upright(math.sans("lookup")))

#let conclusion(s) = $Gamma ⊢ #s$
#let prem(..items) = items.pos().join($quad$)
#let deriv(p, c, nickname) = [
  $frac(#prem(..p), Gamma tack.r #c) quad (tau dash.en #nickname)$
]

#let pderiv(p, c, nickname) = [
  $frac(#prem(..p), #c) quad (#nickname)$
]

#h1[Type System]

#h2[Type Environments]

$
  Gamma = (Sigma, Pi, Delta)
$

$
  Sigma : bb(X) limits(harpoon.rt)^"fin" bb(R)
  quad
  Pi : bb(X) limits(harpoon.rt)^"fin" bb(T)
  quad
  Delta : bb(X) limits(harpoon.rt)^"fin" bb(P)
$

The packet schema environment $Sigma$ maps packet names to ordered field records.
The policy type environment $Pi$ maps policy names to their declared packet types.
The policy body environment $Delta$ maps policy names to their resolved bodies.
Every stored body contains no policy-variable references.

A packet declaration extends the environment with $Gamma[x = r]$.
A policy binding extends it with $Gamma[x : (tau, rho)]$.

$
  Gamma[x = r] = (Sigma[x ↦ r], Pi, Delta)
$

$
  Gamma[x : (tau, rho)] =
  (Sigma, Pi[x ↦ tau], Delta[x ↦ rho])
$

Program checking starts with all three environments empty.
A policy binding updates $Pi$ and $Delta$ together, so $op("dom")(Pi) = op("dom")(Delta)$.

#h2[Typing Judgments]

We use two typing judgments.

$
  Gamma tack.r e : tau
  quad
  Gamma; tau tack.r rho
$

The judgment $Gamma tack.r e : tau$ states that expression $e$ denotes a policy declared for packet type $tau$.
The judgment $Gamma; tau tack.r rho$ states that policy $rho$ is well formed when operating on packets of type $tau$.

#h2[Type Checking]

#let checking-rule(name, premises, result, condition: []) = block(
  width: 100%,
  breakable: false,
  inset: (y: 0.25em),
)[
  #align(center)[
    $display(frac(#prem(..premises), #result)) #condition quad #text(size: 9pt, name)$
  ]
]

#h3[Packet Type Well-Formedness and Field Lookup]


#block(width: 100%, breakable: false)[
  $
    fields_Sigma (x) = lr(\{ f | \{f : beta\} in Sigma(x)\})
    quad quad
    fields_Sigma (x lr(⟨ tau ⟩)) = fields_Sigma (x) ∪ fields_Sigma (tau)
  $

  $
    frac(
      r = lr(\{f_1 : beta_1, dots.h, f_k : beta_k\}) quad
      f_i != f_j " for all " 1 <= i < j <= k,
      wf(r),
    )
  $

  $
    frac(
      Sigma(x) = r quad wf(r),
      wf_Sigma(x),
    )
    quad quad
    frac(
      wf_Sigma(x) quad wf_Sigma(tau) quad
      fields_Sigma (x)
      ∩ fields_Sigma (tau) = ∅,
      wf_Sigma(x lr(⟨ tau ⟩)),
    )
  $

  $
    lookup_Sigma (x, f) = Sigma(x)(f)
    quad quad
    lookup_Sigma (x lr(⟨ tau ⟩), f) =
    cases(
      lookup_Sigma (x, f) quad & "if" f in fields_Sigma (x),
      lookup_Sigma (tau, f) quad & "otherwise",
    )
  $

  $
    op("width")(op("Bit")(n)) = n
    quad
    op("width")(op("IPv4")) = 32
  $
  $
    op("Val")(beta) =
    lr(\{ v in bb(V) | abs(v) <= op("width")(beta) \})
  $
]


#h3[Packet Subtyping]

#let subtype = math.class("relation", $"<:"$)

#checking-rule("SName", (), $x subtype x$)

#checking-rule("SPrefix", (), $x lr(⟨ tau ⟩) subtype x$)

#checking-rule(
  "SNested",
  ($tau_1 subtype tau_2$,),
  $x lr(⟨ tau_1 ⟩) subtype x lr(⟨ tau_2 ⟩)$,
)

For example, $text("Ethernet⟨IPv4⟨TCP⟩⟩") subtype text("Ethernet⟨IPv4⟩")$
because $text("IPv4⟨TCP⟩")subtype text("IPv4")$.

#h3[Predicate Classification]

#block(width: 100%, breakable: false)[
  #grid(
    columns: (1fr, 1fr),
    column-gutter: 1em,
    row-gutter: 0.8em,
    align: center + horizon,

    $ frac(c in lr(\{0, 1\}), test_Delta(c)) $,
    $ frac(#[], test_Delta(f = v)) $,

    $ frac(test_Delta(rho), test_Delta(!rho)) $,
    $ frac(test_Delta(rho), test_Delta(rho "as" tau)) $,

    $
      frac(
        test_Delta(rho_1) quad test_Delta(rho_2),
        test_Delta(rho_1; rho_2),
      )
    $,
    $
      frac(
        test_Delta(rho_1) quad test_Delta(rho_2),
        test_Delta(rho_1 + rho_2),
      )
    $,
    grid.cell(
      colspan: 2,
      $
        frac(
          Delta(x) = rho quad test_Delta(rho),
          test_Delta(x),
        )
      $,
    ),
  )
]


#h3[Policy Variable Resolution]

The function $resolve_(Delta)(rho)$ replaces each policy variable in $rho$ with its resolved body from $Delta$.

#block(width: 100%, breakable: false)[
  #grid(
    columns: (1fr, 1fr),
    column-gutter: 1em,
    row-gutter: 0.8em,
    align: center + horizon,

    grid.cell(
      colspan: 2,
      $
        resolve_(Delta)(a) = a
        quad "where " a in lr(\{0, 1, f = v, f := v, "dup"\})
      $,
    ),

    $ resolve_(Delta)(x) = Delta(x) $,
    $ resolve_(Delta)(!rho) = !resolve_(Delta)(rho) $,
    $ resolve_(Delta)(rho^*) = lr((resolve_(Delta)(rho)))^* $,
    $ resolve_(Delta)(rho "as" tau) = resolve_(Delta)(rho) "as" tau $,

    grid.cell(
      colspan: 2,
      $
        resolve_(Delta)(rho_1 circle.stroked rho_2) =
        resolve_(Delta)(rho_1) circle.stroked resolve_(Delta)(rho_2)
        quad "where " circle.stroked in lr(\{";", +\})
      $,
    ),
  )
]

#h3[Expressions]

#checking-rule("EVar", ($Pi(x) = tau$,), $Gamma tack.r x : tau$)

#checking-rule(
  "EPacket",
  (
    $x in.not op("dom")(Sigma)$,
    $wf(r)$,
    $Gamma[x = r] tack.r e : tau$,
  ),
  $Gamma tack.r "packet" x thick r "in" e : tau$,
)


#checking-rule(
  "ELet",
  (
    $wf_Sigma (tau')$,
    $Gamma; tau' tack.r rho$,
    $rho' = resolve_(Delta)(rho)$,
    $Gamma[x : (tau', rho')] tack.r e : tau$,
  ),
  $Gamma tack.r "let" x : tau' = rho "in" e : tau$,
)

#h3[Policies]

#block(sticky: true)[
  Every policy rule assumes $wf_Sigma(tau)$ for the ambient packet type $tau$.
]

#checking-rule(
  "PDrop / PId / PDup",
  (),
  $Gamma; tau tack.r circle.stroked$,
  condition: $quad "where " circle.stroked in lr(\{0, 1, "dup"\})$,
)

#checking-rule(
  "PTest / PAssign",
  ($lookup_(Sigma) (tau, f) = beta$, $v in op("Val")(beta)$),
  $Gamma; tau tack.r f circle.stroked v$,
  condition: $quad "where " circle.stroked in lr(\{=, :=\})$,
)

#grid(
  columns: (1fr, 1fr),
  column-gutter: 1em,
  row-gutter: 0.8em,
  align: center + horizon,
  checking-rule("PVar", ($Pi(x) = tau$,), $Gamma; tau tack.r x$),
  checking-rule("PNeg", ($Gamma; tau tack.r rho$, $test_Delta(rho)$), $Gamma; tau tack.r !rho$),
)

#checking-rule(
  "PSeq / PUnion",
  (
    $Gamma; tau tack.r rho_1$,
    $Gamma; tau tack.r rho_2$,
  ),
  $Gamma; tau tack.r rho_1 circle.stroked rho_2$,
  condition: $quad "where " circle.stroked in lr(\{";", +\})$,
)

#checking-rule("PStar", ($Gamma; tau tack.r rho$,), $Gamma; tau tack.r rho^*$)

#checking-rule(
  "PAs",
  (
    $x lr(⟨ tau' ⟩) subtype tau$,
    $Gamma; tau' tack.r rho$,
  ),
  $Gamma; tau tack.r rho "as" x lr(⟨ tau' ⟩)$,
)

#checking-rule(
  "PAs-Name",
  ($x subtype tau$, $Gamma; x tack.r rho$),
  $Gamma; tau tack.r rho "as" x$,
)

