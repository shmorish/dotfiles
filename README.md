# DOTFILES

個人的な設定ファイル群を管理するためのリポジトリです。
Nix + Home Manager (standalone) で管理しています。

## 前提

- Apple Silicon Mac (aarch64-darwin)
- 管理者権限 (Nix のインストールに sudo が必要)
- このリポジトリを `~/dotfiles` に clone していること

## インストール方法

```bash
cd ~/dotfiles
make setup
```

`make setup` は次を行います。

1. Nix が無ければ [Determinate Nix Installer](https://github.com/DeterminateSystems/nix-installer) でインストール
2. `home-manager switch --flake ~/dotfiles` で設定ファイルの symlink とパッケージを適用
3. `com.apple.rcd` を無効化 (メディアキーで Music.app が起動しないようにする)
4. macOS の設定: fn キーを標準に、F3 で選択範囲をクリップボードへスクショ。画面ロックは既定の Ctrl+⌘+Q (アップルメニュー項目は defaults で上書き不可)

## 設定を変更したとき

```bash
make switch   # または zsh 上で hms
```

## 依存パッケージの更新

```bash
nix flake update
make switch
```

## プロジェクトごとの Node 切り替え

`flake.nix` の `devShells` に `node22` / `node24` / `node26` を定義しています。
使うときは `nix develop` でシェルに入ります。

```bash
cd ~/Work/some-project
nix develop ~/dotfiles#node22
node --version   # v22.x
```

その場限りで試すだけなら `nix shell nixpkgs#nodejs_22` でも切り替えられます。

## アンインストール方法

```bash
cd ~/dotfiles
make clean          # Home Manager の symlink とプロファイルを外す (Nix は残る)
make nix-uninstall  # Nix 本体を完全に削除する (端末返却時など)
```

## 構成

```
flake.nix        # inputs (nixpkgs, home-manager)、homeConfigurations、Node の devShells
nix/             # Home Manager モジュール
  default.nix    #   ユーザー情報、週次 GC、repo 実体へ symlink する link 関数
  packages.nix   #   CLI / GUI / font のパッケージ一覧
  java.nix       #   JDK (21 が既定、8 は ~/.jdks/zulu-8)
  git.nix        #   git の設定 (~/.config/git/config, ignore を生成)
  dotfiles.nix   #   home/ と config/ と claude/ と vscode/ を ~/、~/.config/、~/.claude/、VS Code のユーザー設定へリンク
  herdr.nix      #   Herdr.app の設定と mod (shmorish/herdr-config、shmorish/herdr-office) を取ってきて配置
  obsidian.nix   #   Obsidian の Vault 設定 (obsidian/) のリンク、自作プラグイン・テーマ (obsidian-toolkit) と Tasks・Auto Link Title プラグインの配置、
                 #   アプリの自動更新の停止、Discord から Daily に書く bot (shmorish/obsidian-discord) の launchd での常駐
home/            # ~/ 直下に置くファイル (.zshrc, .vimrc)
config/          # ~/.config/ 配下 (zsh, nvim, alacritty, herdr, ...)。git は git.nix で生成
claude/          # Claude Code の skill と statusline
obsidian/        # Obsidian の Vault 設定
vscode/          # VS Code のユーザー設定 (settings.json)
Makefile         # setup / switch / clean / nix-uninstall
```

設定ファイルは Nix store にコピーせず、リポジトリ実体への symlink として配置されます (Herdr.app の設定と mod、Obsidian のプラグインとテーマは実ファイルでコピー)。
そのためリポジトリ内のファイルを直接編集すれば即反映されます (新規ファイルの追加時のみ `make switch` が必要)。
