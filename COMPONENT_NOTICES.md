# ライセンスと共通基盤の由来

心理演出（SYNC_MentalFX） Copyright © 2026 VRAMの魔術師

本体、付属の自作Delphi用SDK、フィルターテーブルの共通コードは GNU General Public License v3.0（SPDX: GPL-3.0-only）で配布します。ライセンス全文と無保証条項は同梱の [LICENSE](LICENSE) に収録しています。

v1.0.0 の配布バイナリに対応するソースコードとDelphiプロジェクトは、GitHubの同名タグから入手できます。 [v1.0.0 のソースコード](https://github.com/vramwiz/SYNC_MentalFX/tree/v1.0.0)

## 共通コード

- AviUtl2の接続に使用するSDK型定義は、VRAMの魔術師が作成したDelphi用の実装です。
- SDK型定義、登録処理、DLL公開関数、数値描画の一部は SYNC_WeatherFX から継承しました。ビルド基盤は SYNC_AquaFX、SYNC_ParticleFX、SYNC_Mine、SYNC_PhotoShot を経由しています。
- フィルターテーブルの登録処理は Syncroh2 / SYNC_Lyrics に由来します。ソース内に著作権表示を保持しています。
- READMEのプレビューは心理演出本体が生成した画像です。配布ZIPにはAviUtl2本体、Delphi開発環境、外部画像・音声素材、配布用の `xxhsum.exe` は含まれません。
