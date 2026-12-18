open Typed_netkat

let expect ?input ?(slices = true) source expected =
  let actual = Compiler.compile ?input ~slices source in
  if actual <> expected then
    failwith (Printf.sprintf "%s\nexpected %s\ngot %s" source expected actual)

let reject source =
  match Compiler.compile source with
  | exception Ast.Error _ -> ()
  | result -> failwith ("unexpected success: " ^ source ^ " => " ^ result)

let () =
  let flag = "packet P { flag: bits[1] } flag = 1; flag := 0" in
  expect flag "(x0 == 1 ; x0 := 0)";
  expect ~slices:false flag "(x0 == 1 ; x0 := 0)";
  let host =
    In_channel.with_open_text "examples/host.tnk" In_channel.input_all
  in
  expect host
    "((x[0..16] ~ 0b0000100000000000 ; x[48..80] ~ \
     0b00001010000000000000000000000001) + (x[0..16] ~ 0b0000100000000110 ; \
     (x[16..32] ~ 0b0000000000000001 ; x[32..64] ~ \
     0b00001010000000000000000000000001)))";
  expect
    {|
    packet IPv4 {
      _: bits[72] protocol: bits[8] _: bits[16]
      src: ip4_addr dst: ip4_addr payload: any
    }
    protocol = 4; payload as IPv4 { dst ~ 10.0.0.0/8 }
  |}
    "(x[72..80] ~ 0b00000100 ; x[288..296] ~ 0b00001010)";
  let pair =
    {|
    packet P { f: bits[2] } in
    packet Pair { a: P, b: P }
    let update: P = f := 0b10 in
  |}
  in
  expect ~input:"Pair" ~slices:false
    (pair ^ "a as P {update}; b as P {update}")
    "((x0 := 1 ; x1 := 0) ; (x2 := 1 ; x3 := 0))";
  expect ~slices:false
    {|
    packet Frame { addr: bits[2] data: any }
    let p: Frame = data as Frame { dup; data as Frame { addr := 3 } }; addr = 1 in p
  |}
    "((dup ; (x4 := 1 ; x5 := 1)) ; (x0 == 0 ; x1 == 1))";
  expect "packet IP { _:bits[48] _:bits[48] src:ip4_addr } src ~ 10.0.0.0/9"
    "x[96..105] ~ 0b000010100";
  expect "packet IP { a:ip4_addr } a ~ 0.0.0.0/0" "1";
  expect "packet P { m:MAC_addr } m = aa:bb:cc:dd:ee:ff"
    "x[0..48] ~ 0b101010101011101111001100110111011110111011111111";
  expect "packet P { f:bits[65] } f = 18446744073709551616"
    ("x[0..65] ~ 0b1" ^ String.make 64 '0');
  expect "packet P { f:bits[2] } !f = 0X2 + dup; (f := 0)*"
    "(!(x[0..2] ~ 0b10) + (dup ; (x[0..2] := 0b00)*))";
  expect "packet P { f:bits[1] } let p:P = f = 1 in !p" "!(x0 == 1)";
  List.iter reject
    [
      pair ^ "let p:Pair = update in p";
      pair ^ "let p:Pair = a as Pair {1} in p";
      pair ^ "!update";
      "packet P { x:any y:bits[8] } 1";
      "packet P { x:bits[8] x:any } 1";
      "packet P { x:bits[0] } 1";
      "packet P { x:bits[4] } x := 16";
      "packet P { x:bits[4] } x := 0b2";
      "packet P { x:bits[4] } x as P {1}";
      "packet P { x:ip4_addr } x = 256.0.0.1";
      "packet P { x:ip4_addr } x ~ 1.2.3.4/33";
      "packet P { x:any } x = 1";
      "packet P { outer:any } packet Q { inner:bits[1] } let p:P = outer as Q \
       { outer = 0 } in p";
      "packet P { x:any } let unused:P = y = 1 in 1";
      "packet P { x:any } x as Missing {1}";
      "packet P { x:bits[1] } x := ";
      "packet P { f:bits[1] } let p:P = f = 1 in !(p*)";
      "!dup";
    ]
