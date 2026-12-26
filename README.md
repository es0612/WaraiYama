# わらい山

長く撮った子どもの動画を、家族で囲んで1回見る。笑ったところで画面をたたくと、笑いが山になり、高い山だけの短い動画が残る iPad アプリ。

- 誰の何を: 子どもの動画をつい長く撮るけれど、大事な所を抜き出さないまま眠らせている親
- 画面: みんなで見る → わらいの山 → できあがり
- どこを残すかは、AI でも親ひとりでもなく、その場で笑った人数で決める
- 通信なし。動画は端末の中だけで扱い、元の動画は消さない

くわしくは [docs/concept.md](docs/concept.md)、触れる試作は [docs/prototype.html](docs/prototype.html)（ブラウザで開く）。

## 開発

- iPad だけのアプリ。iPadOS 17 以上、SwiftUI / SwiftData / AVFoundation / Swift Testing
- プロジェクトの元は `app/project.yml`（XcodeGen）。変えて push すると、`xcodeproj` ワークフローが `app/WaraiYama.xcodeproj` を作り直し、iPad のシミュレーターでテストを流してコミットする
- 手元の Mac で先に開くなら `cd app && xcodegen generate`
- 作業は Issue ごとに進める
