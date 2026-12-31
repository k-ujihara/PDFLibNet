# 回帰テスト

`Release|x64` と `Debug|x64` をビルドしてから、次を実行します(約 1 分)。

```
tests\Run-Tests.cmd
```

一部だけを実行する場合:

```
tests\Run-Tests.cmd -Configuration Release -Filter dispose*
```

- すべて通ると終了コード 0、失敗があると 1、実行できないと 2 を返します。
- 記録と出力した画像は `tests\results` に入ります。実行するたびに作り直されます。
- 游明朝がない環境では日本語の検索を、既定の文字コードで日本語を表せない環境(英語版の Windows など)では
  日本語のファイル名を、`SKIP` と表示して省きます。
- テストは 1 つずつ別のプロセスで動くので、異常終了や停止も失敗として記録されます。

| テスト | 内容 |
|---|---|
| text | 文字の取り出し、`ExtractText`、`HasText`(回転、CropBox、解像度) |
| search | 検索(単語単位、大文字と小文字、日本語) |
| render | いろいろなフォントの描画、多すぎる演算子の引数 |
| jpeg | JPEG 画像の描画、JPEG への書き出し |
| numbering, events, dispose-* | 書き出すファイルの番号、進捗と中止、書き出し中の `Dispose` |
| malformed-*, hugemask-* | 壊れたファイルと極端に大きな値 |

## データについて

`data` の PDF は、すべてテスト用に作ったものです。業務用の PDF や、再配布できないフォントを入れないでください。
Windows のフォントを埋め込んだ PDF は、実行のたびに `New-FontPdf.ps1` が `results` に作ります。
