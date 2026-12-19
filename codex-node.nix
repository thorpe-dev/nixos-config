{ config, pkgs, ... }:

{
  # Keep remote workspaces and the ChatGPT login in a non-admin account.
  users.users.codex-node = {
    isNormalUser = true;
    home = "/home/codex-node";
    homeMode = "0700";
  };

  systemd.services.codex-node = {
    description = "Codex remote-control host";
    wantedBy = [ "multi-user.target" ];
    wants = [ "network-online.target" ];
    after = [ "network-online.target" ];
    path = [ config.system.path ];
    serviceConfig = {
      User = "codex-node";
      WorkingDirectory = "/home/codex-node";
      UMask = "0077";
      NoNewPrivileges = true;
      # After the first device login, start this unit to bring the host online.
      ExecCondition = "${pkgs.codex}/bin/codex login status";
      Type = "oneshot";
      RemainAfterExit = true;
      ExecStart = "${pkgs.codex}/bin/codex remote-control start";
      ExecStop = "${pkgs.codex}/bin/codex remote-control stop";
      Restart = "on-failure";
      RestartSec = "15s";
    };
  };
}
