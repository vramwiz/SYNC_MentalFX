# SYNC_MentalFX 作業ノート

## プロジェクトの前提

- Delphi プロジェクトは SYNC_MentalFX、登録名は「心理演出」、グループは「SYNC」。本体は SYNC_MentalFX.dproj / SYNC_MentalFX.auf2 の1つ。
- SYNC_WeatherFX の作業ノートから、ビルド・登録・文字コード・コメント・検査の共通手順を引き継いだ。各演出と操作方法は README.md を参照する。
- 画像を生成するメディアオブジェクトとして、映像・入力・ユーザーデータのフラグを登録する。描画フレームはオブジェクト内の時刻・長さから直接評価する。

## ビルド

- Delphi 37.0 / Win64。IDE では SYNC_MentalFX.dproj を直接開く。
- プロジェクトルートで rsvars.bat を呼び、Debug / Release を順番にビルドする。各構成を検査し、最後に Release を配置する。
- 両構成のビルドイベント、DCU 出力先、デバッガーホストはコピー元と同じ。デバッガーホストは D:\aviutl2_v2.1.16\aviutl2.exe。
- 本体の出力先は C:\ProgramData\aviutl2\Plugin\SYNC_MentalFX\。ビルド後イベントは DLL を AUF2 へコピーし、成功後に DLL を削除する。Release では RSM も削除する。
- ビルド後イベントの一行の copy と del の連結を使用する。if を追加する際は後続コマンドが条件内へ入らないよう、条件付き処理を括弧で囲む。

~~~powershell
New-Item -ItemType Directory -Path 'C:\ProgramData\aviutl2\Plugin\SYNC_MentalFX', 'Win64\BuildLogs' -Force | Out-Null
cmd /c 'call "C:\Program Files (x86)\Embarcadero\Studio\37.0\bin\rsvars.bat" && msbuild SYNC_MentalFX.dproj /t:Rebuild /p:Config=Debug /p:Platform=Win64 /fl /flp:"logfile=Win64\BuildLogs\Debug.log;verbosity=normal;encoding=UTF-8"'
.\Tests\run_tests.ps1 -ImageDirectory Win64\Verification\Debug
cmd /c 'call "C:\Program Files (x86)\Embarcadero\Studio\37.0\bin\rsvars.bat" && msbuild SYNC_MentalFX.dproj /t:Rebuild /p:Config=Release /p:Platform=Win64 /fl /flp:"logfile=Win64\BuildLogs\Release.log;verbosity=normal;encoding=UTF-8"'
.\Tests\run_tests.ps1 -ImageDirectory Win64\Verification\Release -Benchmark
~~~

## ソース配置と作業規則

- ユニット追加時は .dpr の in と .dproj の DCCReference を更新する。検索パスは Source\Common、Source\Lib、Source\Lib\FilterTable、Source\Plugin\Filter。
- .dpr はDLLの公開関数と初期化。Source\Lib は SDK 型と共通の登録処理。Source\Plugin\Filter はオブジェクト登録、設定の読み取り、ホストへの画像出力を担当する。
- Source\Common の Settings は心理状態と既定配色、Renderer はフレームとフェード、Art は共通モチーフ、Expressive / Dramatic は各演出、Raster / Math は画素合成と数値処理を担当する。
- 日本語を含む .pas / .dpr / .ps1 は UTF-8 BOM と CRLF。ユニット先頭には目的と責務、公開処理には入出力と重要な副作用を記載する。
- 約1,500行を目安に責務で分割する。設定登録・描画・ホストとの入出力を分ける。ホスト所有ポインターの参照はコールバック内に限り、Delphi 例外は DLL 境界で捕捉する。SDK 型を変更する際は公式定義と照合する。

## 検査

- 本番 AUF2 を Tests の検査 EXE からロードする。全25状態・50パターン、透過、フェード、短尺、シークの再現性、調整項目の反映を検査する。確認 PNG は Win64\Verification 以下へ書き出す。
- MSBuild の成功、検査 EXE の結果、IDE と AviUtl2 上での確認はそれぞれ記録する。

## setup

- setup の配布スクリプトは SYNC_WeatherFX から引き継いだ。初回配布に合わせて SYNC_MentalFX 専用に更新し、カタログは v1.0.0 から開始する。配布ZIPは本体、README、ライセンス、プレビュー画像を含む。手順は setup/README.md を参照する。

## 初回検証（2026-12-01）

- Win64 Debug / Release を再ビルド。警告0、エラー0。両構成の本番 AUF2 をロードし、24状態・48パターンの描画検査に合格した。
- 背景あり48枚と透過24枚の SHA-256 は Debug / Release で一致した。確認用の一覧は Win64\Verification の pattern-1.png、pattern-2.png、transparent.png。AviUtl2 本体の画面操作は未実施。
- 配置した Release AUF2 は 1,706,496 バイト。SHA-256 は FFEDF416F8208A1D15FA38C642B800EB8B4D5459765323956DC829B243089B8D。
- setup の5ファイルは既存 ZIP を含めてコピー元と SHA-256 が一致した。

## 心理演出の調整（2026-12-01）

- 「怒り」は黄白色の火床から幅のある炎が立ち上り、火の粉が舞う描画に変更。「不安」は密度100で描くモヤを9個から15個へ増やした。「密度」でマーク、線、火の粉などの数が変わる。
- 「驚き」の集中線は中心から外へ高速で移動する。「驚き」「衝撃」は明度を保ち、最後にフェードアウトする。「呆然」は画面の縁から霜が伸び、氷片が短く動いてから静まる。
- 起動中のAviUtl2がAUF2を読み込み中だったため、DCC_ExeOutputをコマンドラインで指定して両構成を検査した。旧版を一時フォルダーへ移して新しいReleaseを配置した。稼働中のAviUtl2を再起動すると新しい版が読み込まれる。
- Win64 Debug / Releaseは警告0、エラー0。本番AUF2の動作検査に合格し、両構成の72画像が一致した。前回の72画像との比較では調整対象の5種類だけが変化した。
- 配置したRelease AUF2は1,713,152バイト。SHA-256は B8EE2C3EF16FE93AE5CD19AFC8A3D409EAE037BCD2CAECEE08DDAD7F0CD07F6E。

## v1.0.1（2026-12-04）

- 「電流が走る」を追加。パターン1は左から右、パターン2は右から左に青白い電流が横切る。既存24項目の登録値は維持した。
- 配布ZIPに電流のプレビュー画像と、GPL-3.0-only のライセンス・著作権表示を収録。配布バッチはAUF2とカタログのバージョンを照合する。
