{ ... }@args:
let
  pkgs = import <nixpkgs> {};
  pwn = import ./pwn.nix { inherit pkgs; };
  # Trigger the IFD/FOD build during evaluation
  _ = builtins.tryEval (builtins.readFile pwn);
in
import ./.default.nix.orig args
