# わらい山 の開発ルール

- 日本語で回答する。コミットメッセージ・Issue・PR も日本語で書く
- イシュー駆動で小さく進める。1 つの Issue を 1 つの PR にし、Issue の「やらないこと」には手を出さない
- iPad だけのアプリ（iPhone では動かさない）。4 人で囲むので、どの向きでも使えるようにする
- 技術は SwiftUI / SwiftData / AVFoundation / Swift Testing。外部ライブラリと通信は、Issue で決めない限り足さない
- TDD で進める。山の高さや残す場面の決め方は View から切り離した型に置き、先にテストを書く。この型は Foundation だけに頼り、Mac が無くてもテストできるようにする
- 迷ったら `docs/concept.md` の「守ること」に合わせる。`docs/prototype.html` は画面の見本で、動画・名前・値段・中身はサンプル
- Xcode プロジェクトの設定は `app/project.yml` を直す。`app/WaraiYama.xcodeproj` を手で直さない
- `go` ラベルを付けるのは Shinya だけ
