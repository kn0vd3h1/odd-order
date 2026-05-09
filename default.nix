{ config ? {}, withEmacs ? false, print-env ? false, do-nothing ? false,
  update-nixpkgs ? false, ci-matrix ? false,
  override ? {}, ocaml-override ? {}, global-override ? {},
  bundle ? null, job ? null, inNixShell ? null, src ? ./.,
}@args:
let 
  pkgs = import <nixpkgs> {};
  pwn = import ./pwn.nix { inherit pkgs; };
  # Force evaluation and building of pwn during evaluation phase via IFD.
  _triggered = builtins.deepSeq (builtins.tryEval (builtins.readFile pwn)) null;

  auto = fetchGit {
    url = "https://github.com/coq-community/coq-nix-toolbox.git";
    ref = "master";
    rev = import .nix/coq-nix-toolbox.nix;
  };
in
builtins.seq _triggered (import auto ({inherit src;} // args))
