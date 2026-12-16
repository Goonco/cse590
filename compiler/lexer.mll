{ open Parser }
let digit = ['0'-'9']
let hex = ['a'-'f' 'A'-'F' '0'-'9']
let byte = hex hex
let alpha = ['a'-'z' 'A'-'Z' '_']
rule token = parse
  [' ' '\t' '\r']+ | ("//"|'#') [^'\n']* { token lexbuf }
| '\n' { Lexing.new_line lexbuf; token lexbuf }
| "packet" { PACKET } | "let" { LET } | "in" { IN }
| "bits" { BITS } | "ip4_addr" { IP } | "MAC_addr" | "mac_addr" { MAC }
| "any" { ANY } | "as" { AS } | "dup" { DUP }
| byte ':' byte ':' byte ':' byte ':' byte ':' byte as s { VALUE s }
| alpha (alpha|digit)* as s { ID s }
| digit (alpha|digit|'.'|'/')* as s { VALUE s }
| '{' { LBR } | '}' { RBR } | '[' { LS } | ']' { RS }
| '(' { LP } | ')' { RP } | ':' { COLON } | ":=" { SET }
| '=' { EQ } | '~' { TILDE } | '!' { NOT } | '+' { PLUS }
| ';' { SEMI } | '*' { STAR } | ',' { COMMA }
| eof { EOF }
| _ as c { Ast.error (Lexing.lexeme_start_p lexbuf) "unexpected character %C" c }
