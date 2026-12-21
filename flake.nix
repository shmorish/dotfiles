{
  description = "sh-morishita dotfiles (Home Manager standalone)";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixpkgs-unstable";
    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    # nixpkgs の openspec は古い (2.2.0) ので公式 flake から入れる。
    # pnpm の依存をハッシュで固定しているので nixpkgs は follows しない。上げるときはタグを変えて `nix flake update openspec`
    openspec.url = "github:Fission-AI/OpenSpec/v2.4.1";
  };

  outputs =
    { nixpkgs, home-manager, ... }@inputs:
    let
      system = "aarch64-darwin";
      username = "sh-morishita";
      pkgs = import nixpkgs {
        inherit system;
        config.allowUnfree = true; # claude-code, github-copilot-cli, vscode
      };
    in
    {
      homeConfigurations.${username} = home-manager.lib.homeManagerConfiguration {
        inherit pkgs;
        extraSpecialArgs = { inherit inputs username; };
        modules = [ ./nix ];
      };

      # プロジェクトごとの Node 切り替え用。`nix develop ~/dotfiles#node22` で入る。
      devShells.${system} =
        let
          nodeShell = nodejs: pkgs.mkShell {
            packages = [ nodejs pkgs.pnpm pkgs.yarn ];
          };
        in
        {
          node22 = nodeShell pkgs.nodejs_22;
          node24 = nodeShell pkgs.nodejs_24;
          node26 = nodeShell pkgs.nodejs_26;
        };
    };
}
