type name = string * Lexing.position
type field_type = Bits of int | Ip | Mac | Any | Named of name
type op = Test | Assign | Prefix

type policy =
  | Const of string
  | Ref of name
  | Field of name * op * name
  | Focus of name * name * policy
  | Sum of policy * policy
  | Seq of policy * policy
  | Neg of Lexing.position * policy
  | Star of policy

type decl =
  | Packet of name * (name * field_type) list
  | Let of name * name * policy

exception Error of Lexing.position * string

let error pos fmt = Printf.ksprintf (fun s -> raise (Error (pos, s))) fmt
