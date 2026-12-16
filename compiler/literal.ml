open Ast

let decimal s =
  String.length s > 0
  && String.for_all (function '0' .. '9' -> true | _ -> false) s

(* Convert arbitrary-width integers by repeated long division by two. *)
let integer pos width s =
  let radix, start =
    if String.starts_with ~prefix:"0x" s || String.starts_with ~prefix:"0X" s
    then (16, 2)
    else if String.starts_with ~prefix:"0b" s then (2, 2)
    else (10, 0)
  in
  let invalid () = error pos "invalid integer %s" s in
  if String.length s = start then invalid ();
  let digits =
    Array.init
      (String.length s - start)
      (fun i ->
        let d =
          match Char.lowercase_ascii s.[start + i] with
          | '0' .. '9' as c -> Char.code c - 48
          | 'a' .. 'f' as c -> Char.code c - 87
          | _ -> invalid ()
        in
        if d >= radix then invalid () else d)
  in
  let bits = Bytes.make width '0' in
  let rec divide first index =
    if first = Array.length digits then Bytes.to_string bits
    else if digits.(first) = 0 then divide (first + 1) index
    else if index < 0 then error pos "%s does not fit in %d bits" s width
    else
      let carry = ref 0 in
      for i = first to Array.length digits - 1 do
        let v = (!carry * radix) + digits.(i) in
        digits.(i) <- v / 2;
        carry := v mod 2
      done;
      if !carry = 1 then Bytes.set bits index '1';
      divide first (index - 1)
  in
  divide 0 (width - 1)

let ipv4 pos s =
  let parts = String.split_on_char '.' s in
  if List.length parts <> 4 || not (List.for_all decimal parts) then
    error pos "expected an IPv4 address";
  String.concat "" (List.map (integer pos 8) parts)

let encode ty op (s, pos) =
  match (ty, op) with
  | Ip, Prefix -> (
      match String.split_on_char '/' s with
      | [ addr; n ] when decimal n -> (
          match int_of_string_opt n with
          | Some k when k <= 32 -> String.sub (ipv4 pos addr) 0 k
          | _ -> error pos "prefix length must be 0..32")
      | _ -> error pos "expected IPv4 address/prefix")
  | _, Prefix -> error pos "prefix tests require ip4_addr"
  | Ip, _ -> ipv4 pos s
  | Mac, _ ->
      let parts = String.split_on_char ':' s in
      if List.length parts <> 6 then error pos "expected a MAC address";
      integer pos 48 ("0x" ^ String.concat "" parts)
  | Bits n, _ -> integer pos n s
  | (Named _ | Any), _ -> error pos "use focus to access a payload"
