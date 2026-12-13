# SuperSimpleDiskBar

[English](README.md) · **日本語**

macOS のメニューバーに、選んだディスクの空き容量と使用率を `174Gi 空き · 60% 使用` のように表示します。クリックするとメニューが開き、先頭にアプリ名とバージョンが表示されます。

メニューと容量表示は macOS の優先言語に合わせて英語、日本語、スペイン語、韓国語、中国語（簡体字・繁体字）に切り替わります。優先言語に対応するものがない場合は英語で表示します。

- **対象設定** で起動ディスク（既定は `/System/Volumes/Data`）またはマウント済みのほかのディスクを選べます。非表示のボリュームは一覧から除外します。選択したマウント先は次回起動時も引き継ぎます。
- **表示単位** で GiB（既定、`df -h`、1024 基準）と GB（`df -H`、1000 基準）を切り替えられます。メニューバーには `174Gi` や `187G` のように `df` の表記をそのまま使います。選んだ単位は次回起動時も引き継ぎます。
- **ストレージ設定を開く** でシステム設定の「一般 → ストレージ」を開きます。
- **ログイン時に起動** で自動起動のオン・オフを切り替えます（初期設定はオフ）。メニューを開くたびに macOS の設定がチェックマークに反映されます。許可を求められたら、ダイアログの「ログイン項目を開く」から SuperSimpleDiskBar の自動起動を許可してください。
- **終了** でアプリを終了します。

起動時と対象・表示単位の変更時に `/bin/df` を実行し、以降 60 秒ごとに `Avail` と `Capacity` の表示を更新します。マウント先の絶対パスはシェルを介さず、1 個の引数として渡します。ディスクの取り外しなどで取得に失敗すると `Disk —` を表示し、次の更新で再試行します。

## テスト・ビルド・起動

macOS 13 以降と Swift 6.0 以降を使用します。外部パッケージは不要です。

```sh
swift test
./build-app.sh
open dist/SuperSimpleDiskBar.app
```

`build-app.sh` は `swift build -c release` を実行し、実行ファイル、`Info.plist`、アイコン、各言語の `Resources/*.lproj/Localizable.strings` を `dist/SuperSimpleDiskBar.app` にまとめてローカル用にアドホック署名します。

macOS 26 以降のアイコン表示に対応するには、Xcode 26 以降を選択した環境でビルドしてください。`actool` が Icon Composer 形式の `Resources/SuperSimpleDiskBar.icon` から `Assets.car` と互換用の `.icns` を生成します。Command Line Tools のみの環境や古い Xcode では、従来の `Resources/SuperSimpleDiskBar.icns` を使います。

インストールは不要です。`LSUIElement` が有効なので Dock にアイコンは表示されません。
