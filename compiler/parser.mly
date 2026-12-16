%{
open Ast
let at s = s, Parsing.rhs_start_pos 1
%}
%token PACKET LET IN BITS IP MAC ANY AS DUP
%token LBR RBR LS RS LP RP COLON EQ SET TILDE NOT PLUS SEMI STAR COMMA EOF
%token <string> ID VALUE
%left PLUS
%left SEMI
%nonassoc NOT
%left STAR
%start program
%type <Ast.decl list * Ast.policy> program
%%
program:
  policy EOF { [], $1 }
| declaration program { let ds,p = $2 in $1::ds,p }
;
declaration:
  PACKET id LBR fields RBR opt_in { Packet ($2,$4) }
| LET id COLON id EQ policy IN { Let ($2,$4,$6) }
;
opt_in: /* empty */ {} | IN {};
fields:
  id COLON ty separator fields { ($1,$3)::$5 }
| id COLON ty separator { [$1,$3] }
;
separator: /* empty */ {} | COMMA {} | SEMI {};
ty:
  BITS LS value RS {
    let s,pos = $3 in
    match int_of_string_opt s with
    | Some n when n > 0 && String.for_all (function '0'..'9' -> true | _ -> false) s -> Bits n
    | _ -> error pos "expected a positive decimal bit width" }
| IP { Ip } | MAC { Mac } | ANY { Any } | id { Named $1 }
;
id: ID { at $1 };
value: VALUE { at $1 };
policy:
  value { match $1 with ("0"|"1" as s),_ -> Const s | _,pos -> error pos "expected 0 or 1" }
| DUP { Const "dup" }
| id { Ref $1 }
| id EQ value { Field ($1,Test,$3) }
| id SET value { Field ($1,Assign,$3) }
| id TILDE value { Field ($1,Prefix,$3) }
| id AS id LBR policy RBR { Focus ($1,$3,$5) }
| LP policy RP { $2 }
| NOT policy { Neg (Parsing.rhs_start_pos 1,$2) }
| policy STAR { Star $1 }
| policy PLUS policy { Sum ($1,$3) }
| policy SEMI policy { Seq ($1,$3) }
;
