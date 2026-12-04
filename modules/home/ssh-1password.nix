{ pkgs, ... }:

{
  programs.ssh = {
    enable = true;
    enableDefaultConfig = false;
    settings."*" = {
      IdentityAgent =
        if pkgs.stdenv.hostPlatform.isDarwin then
          ''"~/Library/Group Containers/2BUA8C4S2C.com.1password/t/agent.sock"''
        else
          "~/.1password/agent.sock";
      # Stops ssh from quietly falling back to on-disk ~/.ssh keys when the
      # 1Password agent socket is missing.
      IdentitiesOnly = true;
    };
  };
}
