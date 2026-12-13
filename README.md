# SuperSimpleDiskBar

macOS のメニューバーに、内蔵 SSD の空き容量と使用率を `174Gi 空き · 60% 使用` のように表示します。表示をクリックして「終了」を選ぶとアプリが終了します。

起動時と以降 60 秒ごとに `/bin/df -h /System/Volumes/Data` を実行し、`Avail` と `Capacity` を単位や桁数も含めてそのまま使います。実行または解析に失敗すると `Disk —` を表示し、次の更新で再試行します。

## テスト・ビルド・起動

macOS 13 以降と Swift 6.0 以降を使用します。外部パッケージは不要です。

```sh
swift test
./build-app.sh
open dist/SuperSimpleDiskBar.app
```

`build-app.sh` は `swift build -c release` を実行し、実行ファイルと `Info.plist` を `dist/SuperSimpleDiskBar.app` にまとめてローカル用にアドホック署名します。インストールは不要です。`LSUIElement` が有効なので Dock にアイコンは表示されません。
