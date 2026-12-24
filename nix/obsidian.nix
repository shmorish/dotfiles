{ config, lib, pkgs, link, ... }:
let
  # Vault のノートは別の Git repo (shmorish/obsidian) で管理し、その .gitignore で .obsidian/ を外している
  vault = "${config.home.homeDirectory}/Private/obsidian/.obsidian";
  # 自作のプラグインとテーマ。obsidian-toolkit の CI が変換して Release に置いたものを取ってくる（ここではビルドしない）。
  # 変えたらそちらで manifest.json の version を上げて push し（CI がタグと Release を作る）、ここの URL のタグと hash を上げる
  toolkit = pkgs.fetchzip {
    url = "https://github.com/shmorish/obsidian-toolkit/releases/download/v0.7.4/obsidian-toolkit.tar.gz";
    hash = "sha256-LRK3fuuLi1MUFla31pw2fCw+nG6s0GivT5oTtxkSHjQ=";
    stripRoot = false;
  };
  # community プラグインは、リリースにあるビルド済みファイルをバージョン固定で取ってくる。
  # 有効にするため obsidian/community-plugins.json にも id を書いている
  release = name: url: files: pkgs.linkFarm name (lib.mapAttrsToList (f: hash: {
    name = f;
    path = pkgs.fetchurl { url = "${url}/${f}"; inherit hash; };
  }) files);
  # Tasks。自作するには重いので community 版を使う。
  # 今は日本語訳を足した fork（8.6.0 + 日本語訳）を使っている。本家に日本語訳が入った版が出たら、本家の repo とその版に戻す
  tasks = release "obsidian-tasks-plugin" "https://github.com/shmorish/obsidian-tasks/releases/download/8.6.0-ja.1" {
    "main.js" = "sha256-IbOdoSQkEhm1ivbTbDyJCcUkVqGsKdk1EDhi1XvWBNk=";
    "manifest.json" = "sha256-LvyI356XMkc2DUhrQgeRwmbIgkUWkZMDuUjQGS4VkSc=";
    "styles.css" = "sha256-1w2OvUH8I7/V1Zhzsak+2VVLFUVGo+Y3vU4ELmLRzyM=";
  };
  # URL を貼るとページのタイトルでリンクにする
  autoLinkTitle = release "obsidian-auto-link-title" "https://github.com/zolrath/obsidian-auto-link-title/releases/download/1.5.5" {
    "main.js" = "sha256-6ydJi/0F3Fw4R90HL1Ve1MAq7OJEUQQsLtsl/JYfOL4=";
    "manifest.json" = "sha256-IZFsjI+hmW04/HnmBkth9BxrNNXU6t2vNvGEMrP0mhE=";
    "styles.css" = "sha256-BA2Zx4es+Q26Q3TCG2dBfd5DrMWe1KubzuUQv7xFCLI=";
  };
in
{
  # Vault の設定は repo 実体へ symlink。Obsidian は symlink 越しに書くので、画面で変えた設定はそのまま repo に入る
  # (HM の programs.obsidian は store への読み取り専用リンクになり、変更が黙って捨てられる)。
  # workspace.json などの開いているタブや表示状態は管理しない
  home.file = lib.mapAttrs' (n: v: lib.nameValuePair "Private/obsidian/.obsidian/${n}" v) (link "obsidian" [
    "app.json" "appearance.json" "core-plugins.json" "hotkeys.json" "community-plugins.json"
    "templates.json" "daily-notes.json" "types.json"
  ]);

  # プラグインとテーマは実ファイルでコピーする（make dev で手元のビルドを上書きして試せるように）。
  # プラグインのフォルダは消さないので、Obsidian が書く data.json は残る。前の世代の symlink が消えてから置くので linkGeneration の後
  home.activation.obsidianToolkit = lib.hm.dag.entryAfter [ "linkGeneration" ] ''
    run mkdir -p "${vault}/plugins/toolkit" "${vault}/themes"
    run ${pkgs.coreutils}/bin/cp --no-preserve=mode ${toolkit}/plugin/* "${vault}/plugins/toolkit/"
    run rm -rf "${vault}/themes/Mono"
    run ${pkgs.coreutils}/bin/cp -R --no-preserve=mode ${toolkit}/themes/Mono "${vault}/themes/"
    # store のパス /nix/store/<hash>-<プラグイン id> の id をフォルダ名にする
    for p in ${tasks} ${autoLinkTitle}; do
      d="${vault}/plugins/''${p#*-}"
      run mkdir -p "$d"
      run ${pkgs.coreutils}/bin/cp -L --no-preserve=mode "$p"/* "$d/"
    done
  '';

  # Obsidian は Nix で入れて更新するので、アプリ自身には更新させない（設定 → 一般 → 自動更新 のオフと同じ）。
  # obsidian.json は Obsidian が Vault の一覧を書き込むファイルなので、symlink にせず updateDisabled だけを足す
  home.activation.obsidianNoUpdate = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    f="${config.home.homeDirectory}/Library/Application Support/obsidian/obsidian.json"
    if [ -f "$f" ] && [ ! -v DRY_RUN ]; then
      ${pkgs.jq}/bin/jq '.updateDisabled = true' "$f" > "$f.tmp" && mv "$f.tmp" "$f"
    fi
  '';

  # Discord に送ったメモやタスクを今日の Daily に足す bot（shmorish/obsidian-discord）。ログインしたら起動し、落ちたら起こし直す。
  # repo は ~/Private/obsidian-discord に clone して npm install し、.env にトークンを書いておく（ここでは管理しない）
  launchd.agents.obsidian-discord = {
    enable = true;
    config = {
      ProgramArguments = [ "${pkgs.nodejs_latest}/bin/node" "--env-file=.env" "bot.ts" ];
      WorkingDirectory = "${config.home.homeDirectory}/Private/obsidian-discord";
      RunAtLoad = true;
      KeepAlive = true;
      ThrottleInterval = 30;
      StandardOutPath = "${config.home.homeDirectory}/Library/Logs/obsidian-discord.log";
      StandardErrorPath = "${config.home.homeDirectory}/Library/Logs/obsidian-discord.log";
    };
  };
}
