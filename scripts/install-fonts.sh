#!/bin/bash

set -euo pipefail

# インストールするフォント（configs のターミナル設定が使うもののみ）
# - Hack Nerd Font: Ghostty
# - MesloLGS Nerd Font: WezTerm / VSCode / p10k 推奨フォント
# 名前は Nerd Fonts のリリースに付いているアーカイブ名（<名前>.tar.xz）。
FONTS=(Hack Meslo)

# Nerd Fonts のリリース。上げるときはここを書き換える。
# 以前は nerd-fonts リポジトリを clone して上流の install.sh を呼んでいたが、
# install.sh の引数の形が変わって動かなくなったため、バージョンを固定して
# リリースのアーカイブを直接取得する（clone も GitHub API も使わない）。
NERD_FONTS_VERSION="${NERD_FONTS_VERSION:-v3.5.1}"
RELEASE_URL="https://github.com/ryanoasis/nerd-fonts/releases/download/$NERD_FONTS_VERSION"

# インストール先（上流の install.sh と同じ場所）
if [ "$(uname)" = "Darwin" ]; then
    FONT_DIR="${FONT_DIR:-$HOME/Library/Fonts/NerdFonts}"
else
    FONT_DIR="${FONT_DIR:-${XDG_DATA_HOME:-$HOME/.local/share}/fonts/NerdFonts}"
fi

required=(curl tar)
# GNU tar は .tar.xz の展開に xz コマンドを使う（macOS の tar は単体で展開できる）
if [ "$(uname)" != "Darwin" ]; then
    required+=(xz)
fi
for cmd in "${required[@]}"; do
    if ! command -v "$cmd" >/dev/null 2>&1; then
        echo "Missing tool: $cmd" >&2
        exit 1
    fi
done

printf "Installing fonts (%s): %s\n" "$NERD_FONTS_VERSION" "${FONTS[*]}"

tmp_dir="$(mktemp -d)"
trap 'rm -rf -- "$tmp_dir"' EXIT

mkdir -p "$FONT_DIR"

for font in "${FONTS[@]}"; do
    archive="$tmp_dir/$font.tar.xz"
    extract_dir="$tmp_dir/$font"

    echo "Downloading $font..."
    # curl のバージョンによっては --retry 付きだと 404 でも終了コード 0 を返すため、
    # 終了コードに加えてファイルができたかも確かめる
    if ! curl -fsSL --retry 3 -o "$archive" "$RELEASE_URL/$font.tar.xz" || [ ! -s "$archive" ]; then
        echo "Failed to download $RELEASE_URL/$font.tar.xz" >&2
        exit 1
    fi

    mkdir -p "$extract_dir"
    tar -xf "$archive" -C "$extract_dir"

    count="$(find "$extract_dir" -type f \( -name '*.ttf' -o -name '*.otf' \) | wc -l | tr -d ' ')"
    if [ "$count" -eq 0 ]; then
        echo "No font files found in $font.tar.xz" >&2
        exit 1
    fi
    find "$extract_dir" -type f \( -name '*.ttf' -o -name '*.otf' \) -exec cp -f {} "$FONT_DIR/" \;
    echo "Installed $font ($count files) into $FONT_DIR"
done

# Linux ではフォントのキャッシュを作り直す（macOS は置くだけで認識される）
if command -v fc-cache >/dev/null 2>&1; then
    fc-cache -f "$FONT_DIR"
fi

echo "Installed fonts!!"
