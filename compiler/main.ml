open Typed_netkat

let () =
  let input = ref None and slices = ref false and file = ref None in
  Arg.parse
    [
      ("--type", Arg.String (fun s -> input := Some s), "NAME entry packet type");
      ("--slices", Arg.Set slices, " print half-open bit slices");
    ]
    (fun path ->
      match !file with
      | None -> file := Some path
      | Some _ -> raise (Arg.Bad "expected one input file"))
    "main.exe [--type NAME] [--slices] [FILE]";
  try
    let source =
      match !file with
      | None -> In_channel.input_all stdin
      | Some path -> In_channel.with_open_text path In_channel.input_all
    in
    print_endline (Compiler.compile ?input:!input ~slices:!slices source)
  with
  | Ast.Error (p, msg) ->
      Printf.eprintf "%s:%d:%d: %s\n"
        (Option.value ~default:"<stdin>" !file)
        p.pos_lnum
        (p.pos_cnum - p.pos_bol + 1)
        msg;
      exit 1
  | Sys_error msg ->
      prerr_endline msg;
      exit 1
