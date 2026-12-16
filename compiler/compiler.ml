open Ast

let lookup kind env (key, pos) =
  match List.assoc_opt key env with
  | Some x -> x
  | None -> error pos "unknown %s %s" kind key

let add pos a b =
  if b > max_int - a then error pos "packet offset overflow";
  a + b

type layout = {
  width : int option;
  fields : (string * (int * field_type)) list;
}

let layout packets fields =
  let rec loop offset acc = function
    | [] -> { width = offset; fields = acc }
    | ((key, pos), ty) :: rest ->
        let base =
          match offset with
          | None -> error pos "variable-width payload must be last"
          | Some n -> n
        in
        if List.mem_assoc key acc then error pos "duplicate field %s" key;
        let width =
          match ty with
          | Bits n -> Some n
          | Ip -> Some 32
          | Mac -> Some 48
          | Any -> None
          | Named name -> (lookup "packet" packets name).width
        in
        let acc = if key = "_" then acc else (key, (base, ty)) :: acc in
        loop (Option.map (add pos base) width) acc rest
  in
  loop (Some 0) [] fields

(* Keep bindings relative to their input, so each use can have a different base. *)
type term =
  | Atom of string
  | Slice of Lexing.position * int * op * string
  | Shift of Lexing.position * int * term
  | Binary of string * term * term
  | Not of term
  | Repeat of term

type binding = { input : string; predicate : bool; body : term }

let check packets bindings input policy =
  let rec visit input p =
    let field name =
      let ctx =
        lookup "packet (specify --type for the entry policy)" packets
          (input, snd name)
      in
      lookup ("field in " ^ input ^ ":") ctx.fields name
    in
    match p with
    | Const s -> (Atom s, s <> "dup")
    | Ref ((key, pos) as name) ->
        let b = lookup "policy" bindings name in
        if input <> b.input then
          error pos "%s expects %s, found %s" key b.input input;
        (b.body, b.predicate)
    | Field (name, op, v) ->
        let offset, ty = field name in
        let bits = Literal.encode ty op v in
        (Slice (snd name, offset, op, bits), op <> Assign)
    | Focus (name, ((target, pos) as packet), inner) ->
        let offset, ty = field name in
        ignore (lookup "packet" packets packet);
        (match ty with
        | Any -> ()
        | Named (n, _) when n = target -> ()
        | _ -> error pos "cannot focus %s as %s" (fst name) target);
        let body, pred = visit target inner in
        (Shift (pos, offset, body), pred)
    | Sum (a, b) | Seq (a, b) ->
        let x, px = visit input a in
        let y, py = visit input b in
        (Binary ((match p with Sum _ -> " + " | _ -> " ; "), x, y), px && py)
    | Neg (pos, a) ->
        let x, pred = visit input a in
        if not pred then error pos "negation requires a predicate";
        (Not x, true)
    | Star a -> (Repeat (fst (visit input a)), false)
  in
  let body, predicate = visit input policy in
  { input; predicate; body }

let render slices term =
  let buf = Buffer.create 256 in
  let write = Buffer.add_string buf in
  let rec emit base = function
    | Atom s -> write s
    | Shift (pos, n, t) -> emit (add pos base n) t
    | Binary (op, a, b) ->
        write "(";
        emit base a;
        write op;
        emit base b;
        write ")"
    | Not t ->
        write "!(";
        emit base t;
        write ")"
    | Repeat t ->
        write "(";
        emit base t;
        write ")*"
    | Slice (pos, n, op, bits) ->
        let lo = add pos base n in
        let hi = add pos lo (String.length bits) in
        let symbol =
          if op = Assign then ":="
          else if slices && String.length bits > 1 then "~"
          else "=="
        in
        if hi = lo then write "1"
        else if String.length bits = 1 then
          Printf.bprintf buf "x%d %s %c" lo symbol bits.[0]
        else if slices then
          Printf.bprintf buf "x[%d..%d] %s 0b%s" lo hi symbol bits
        else (
          write "(";
          String.iteri
            (fun i bit ->
              if i > 0 then write " ; ";
              Printf.bprintf buf "x%d %s %c" (lo + i) symbol bit)
            bits;
          write ")")
  in
  emit 0 term;
  Buffer.contents buf

let compile ?input ?(slices = false) source =
  let lexbuf = Lexing.from_string source in
  let decls, entry =
    try Parser.program Lexer.token lexbuf
    with Parsing.Parse_error ->
      error
        (Lexing.lexeme_start_p lexbuf)
        "syntax error near %S" (Lexing.lexeme lexbuf)
  in
  let packets, bindings =
    List.fold_left
      (fun (packets, bindings) -> function
        | Packet ((key, pos), fields) ->
            if List.mem_assoc key packets then
              error pos "duplicate packet %s" key;
            ((key, layout packets fields) :: packets, bindings)
        | Let ((key, _), name, p) ->
            ignore (lookup "packet" packets name);
            (packets, (key, check packets bindings (fst name) p) :: bindings))
      ([], []) decls
  in
  let rec infer = function
    | Ref name -> Some (lookup "policy" bindings name).input
    | Seq (a, b) | Sum (a, b) -> (
        match infer a with None -> infer b | x -> x)
    | Neg (_, a) | Star a -> infer a
    | _ -> None
  in
  let root =
    match input with
    | Some n ->
        ignore (lookup "packet" packets (n, lexbuf.lex_curr_p));
        n
    | None -> (
        match (infer entry, packets) with
        | Some n, _ | None, [ (n, _) ] -> n
        | _ -> "<unspecified>")
  in
  render slices (check packets bindings root entry).body
