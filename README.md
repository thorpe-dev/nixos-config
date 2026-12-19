# NixOS configuration

Keep all five Nix files together when deploying to `/etc/nixos`. Two are machine-specific and excluded from Git.

1. Copy `local.example.nix` to `local.nix` and set the hostname (`hostName`), existing admin username, display name and time zone. This account gets passwordless sudo.
2. Use the target machine's own `hardware-configuration.nix`. Preserve the existing file when updating a host.
3. Review the SSH, firewall and Tailscale settings before switching. SSH requires a key and is allowed through the firewall on `tailscale0`. Tailscale advertises an exit node.

Keep credentials out of the Nix files, including `local.nix`.
