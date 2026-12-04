# SYNC_MentalFX の配布ZIP

リリース用の SYNC_MentalFX.auf2 を用意し、カタログの対象バージョンと公開日を設定します。バッチはAUF2のファイルバージョンとカタログ末尾のバージョンを照合します。配布ZIPを作成し、収録したAUF2のXXH3-128をカタログへ記録します。

~~~bat
setup\make_release_zip.bat
~~~

AUF2の既定の参照先は C:\ProgramData\aviutl2\Plugin\SYNC_MentalFX です。ハッシュ計算に使う xxhsum.exe は Win64\Dependencies\xxHash-0.8.4 に置くか、PATHに登録してください。 [xxHash公式Windows版](https://github.com/Cyan4973/xxHash/releases/download/v0.8.4/xxhsum_win64_v0_8_4.zip)

参照先を指定して梱包する場合は次のように実行します。

~~~bat
setup\make_release_zip.bat -ReleaseDirectory "D:\Release\SYNC_MentalFX" -XxhsumPath "D:\Tools\xxhsum.exe"
~~~

ZIPには SYNC_MentalFX フォルダーの下に本体、README、LICENSE、COMPONENT_NOTICES、およびREADMEのプレビュー画像が入ります。作成した SYNC_MentalFX.zip と SYNC_MentalFX.catalog.json を、同じバージョンのGitHubリリースへ添付します。
