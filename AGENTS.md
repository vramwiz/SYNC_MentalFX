# SYNC_MentalFX の作業規則

- 作業開始時に note.md と README.md を確認する。
- 本番は SYNC_MentalFX.dproj / SYNC_MentalFX.auf2 の1つ。描画検査では同じ本番 AUF2 をロードする。
- Win64 Debug / Release のビルドと検査を note.md の手順で行う。最後に Release を配置する。設定とビルドイベントの変更は必要な範囲に限る。
- ユニット追加時は .dpr、.dproj、必要に応じて検索パスを更新する。日本語を含む Delphi / PowerShell ソースは UTF-8 BOM / CRLF。
- SDK 型の配置を変更する際は公式定義と照合する。ホスト所有ポインターはコールバックの外へ保持せず、Delphi 例外を DLL 境界で捕捉する。
- コピー元のプロジェクト、ユーザーの AUP2、他のプラグインは変更しない。setup の配布設定は配布作業を依頼されたときに変更する。
