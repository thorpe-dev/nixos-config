# NixOS configuration

Keep all five Nix files together when deploying to `/etc/nixos`. Two are machine-specific and excluded from Git.

1. Copy `local.example.nix` to `local.nix` and set the hostname (`hostName`), existing admin username, display name and time zone. This account gets passwordless sudo. The name `codex-node` is reserved for the service account.
2. Use the target machine's own `hardware-configuration.nix`. Preserve the existing file when updating a host.
3. Review the SSH, firewall and Tailscale settings before switching. SSH requires a key and is allowed through the firewall on `tailscale0`. Tailscale advertises an exit node.

Keep credentials out of the Nix files, including `local.nix`.

The target Codex package must support `codex remote-control --no-daemon`. After signing in as `codex-node`, run `sudo systemctl start codex-node` from the admin account. Systemd supervises the foreground process and restarts it after 15 seconds if it exits.

Weekly Nix garbage collection prunes old profile generations with a 30-day rollback window. The boot menu lists up to 10 configurations.
