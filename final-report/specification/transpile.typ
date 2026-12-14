#import "./settings.typ": *
#import "./type-systems.typ": wf

#let subst = math.op(math.upright(math.sans("subst")))

#h1[Transpile]

#h3[Policy Variable Substitution]

The function $subst_Delta (rho)$ substitutes
the policy body $Delta(x)$ for each policy variable $x$
occurring in $rho$.

#let subst-rule(eq) = box(inset: (x: 0.55em), eq)

#align(center)[
  #block(width: 70%, breakable: false)[
    #set par(leading: 2em)

    #subst-rule(
      $subst_Delta (a) = a
      quad "where" a in lr(\{0, 1, f = v, f := v, "dup"\})$,
    )
    #subst-rule($subst_Delta (x) = Delta(x)$)
    #subst-rule($subst_Delta (!rho) = !subst_Delta (rho)$)
    #subst-rule($subst_Delta (rho^*) = lr((subst_Delta (rho)))^*$)
    #subst-rule(
      $subst_Delta (rho "as" tau) = subst_Delta (rho) "as" tau$,
    )
    #subst-rule(
      $subst_Delta (rho_1 circle.stroked rho_2) =
      subst_Delta (rho_1) circle.stroked subst_Delta (rho_2)
      quad "where" circle.stroked in lr(\{";", +\})$,
    )
  ]
]

#h2[Iteration]

#h3[Abstract Packet Collection]

$
  bb(L) := lr(
    \{
    lr(⟨ b, s, t ⟩) mid(|) b, s, t in bb(Z)_(>= 0), s < t
    \}
  )
$


$
  Lambda : bb(X) limits(harpoon.rt)^"fin"
  lr(
    (
      bb(Z)_(>= 0) arrow.r
      lr((bb(X) limits(harpoon.rt)^"fin" bb(L)))
    )
  )
$

#let width = math.op("width")
#let layout = math.op("layout")
#let collect = math.op("collect")

$
          r & = lr(\{f_1 : beta_1, dots.h, f_k : beta_k\}) \
        s_i & = sum_(j = 1)^(i - 1) width(beta_j) \
        t_i & = s_i + width(beta_i) \
  layout(r) & = b ↦ lr(\{f_i ↦ lr(⟨b, s_i, t_i⟩) mid(|) 1 <= i <= k\})
$

$
  frac(
    Lambda[x ↦ layout(r)] tack.r e ⇓ Lambda',
    Lambda tack.r "packet" x thick r "in" e ⇓ Lambda',
  )
  quad "C-Packet"
$

$
  frac(
    Lambda tack.r e ⇓ Lambda',
    Lambda tack.r "let" x : tau = rho "in" e ⇓ Lambda',
  )
  quad "C-Let"
$

$
  frac(
    #[],
    Lambda tack.r x ⇓ Lambda,
  )
  quad "C-Var"
$

#let collectTypeVar = math.op("collect_type_var")

$
                           collectTypeVar(x) & = ∅ \
   collectTypeVar("packet" x thick r "in" e) & = collectTypeVar(e) \
  collectTypeVar("let" x : tau = rho "in" e) & =
                                               lr(\{tau\}) ∪ collectTypeVar(rho) ∪ collectTypeVar(e)
$

$
                           collectTypeVar(a) & = ∅
                                               quad a in lr(\{0, 1, x, f = v, f := v, "dup"\}) \
                        collectTypeVar(!rho) & = collectTypeVar(rho) \
                       collectTypeVar(rho^*) & = collectTypeVar(rho) \
  collectTypeVar(rho_1 circle.stroked rho_2) & =
                                               collectTypeVar(rho_1) ∪ collectTypeVar(rho_2)
                                               quad circle.stroked in lr(\{";", +\}) \
                collectTypeVar(rho "as" tau) & = collectTypeVar(rho) ∪ lr(\{tau\})
$

#h3[Packet Type Layouts]

$
  M : bb(T) limits(harpoon.rt)^"fin"
  lr((bb(X) limits(harpoon.rt)^"fin" bb(L)))
$

#let register = $op("register")_Lambda$

$
  w_x = max lr(
    \{
    t mid(|) lr(⟨0, s, t⟩) in op("ran")(Lambda(x)(0))
    \}
  )
$

$
                register(x)(b) & = Lambda(x)(b) \
  register(x lr(⟨ sigma ⟩))(b) & =
                                 Lambda(x)(b) ∪ register(sigma)(b + w_x)
$

$
  M_e = lr(
    \{
    tau ↦ register(tau)(0)
    mid(|) tau in collectTypeVar(e)
    \}
  )
$
