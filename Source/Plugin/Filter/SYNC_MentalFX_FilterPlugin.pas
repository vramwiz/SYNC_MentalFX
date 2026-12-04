unit SYNC_MentalFX_FilterPlugin;

// Copyright (c) 2026 VRAMの魔術師
// SPDX-License-Identifier: GPL-3.0-only
// メディアオブジェクトを登録し、フレーム画像をAviUtl2へ渡す。

interface

uses AviUtl2FilterTypes;

const
  MENTALFX_REQUIRED_VERSION = 2011600;

// 初回にコールバックを登録する。戻り値はDLL所有で、呼出側は解放しない。
function GetMentalFXFilterTable: PFILTER_PLUGIN_TABLE;

implementation

uses System.SyncObjs, System.SysUtils, Winapi.Windows, PluginFilterTable,
  MentalFX_Parameters, MentalFX_Settings, MentalFX_Renderer, MentalFX_Raster;

type
  TMentalSession = class
  private
    // インスタンスの描画バッファを、ホストへの転送が終わるまで保護する。
    FLock: TCriticalSection;
    FRaster: TMentalRaster;
  public
    constructor Create;
    destructor Destroy; override;
    // ホスト情報を呼出中だけ借用し、画像を書き込んだ場合に1を返す。
    function Render(Video: PFILTER_PROC_VIDEO): Byte;
  end;

var
  TableInitialized: Boolean;

constructor TMentalSession.Create;
begin
  inherited;
  FLock := TCriticalSection.Create;
  FRaster := TMentalRaster.Create;
end;

destructor TMentalSession.Destroy;
begin
  FRaster.Free;
  FLock.Free;
  inherited;
end;

function TMentalSession.Render(Video: PFILTER_PROC_VIDEO): Byte;
var
  Width, Height: Integer;
  FrameSeconds: Double;
  Settings: TMentalSettings;
begin
  Result := 0;
  if (Video^.Scene = nil) or not Assigned(Video^.SetImageData) then Exit;
  Width := Video^.Scene^.Width;
  Height := Video^.Scene^.Height;
  if (Width <= 0) or (Height <= 0) or (Width > MENTAL_MAX_SIDE) or
    (Height > MENTAL_MAX_SIDE) or (Int64(Width)*Height > MENTAL_MAX_PIXELS) then Exit;
  FrameSeconds := 1/30;
  if (Video^.Scene^.Rate > 0) and (Video^.Scene^.Scale > 0) then
    FrameSeconds := Video^.Scene^.Scale / Video^.Scene^.Rate;
  Settings := ReadMentalSettings;

  FLock.Acquire;
  try
    FRaster.BeginFrame(Width, Height);
    RenderMentalFrame(FRaster, Settings, Video^.Object_^.Frame, Video^.Object_^.FrameTotal,
      Video^.Object_^.Time, Video^.Object_^.TimeTotal, FrameSeconds);
    // SetImageDataは画素を呼出中に転送する。借用先をフレーム間に保持させない。
    Video^.SetImageData(FRaster.Buffer, Width, Height);
    Result := 1;
  finally
    FLock.Release;
  end;
end;

// ホスト所有のフレーム情報を借り、画像を返せたときだけ1を返す。
function ProcVideo(Video: PFILTER_PROC_VIDEO): Byte; cdecl;
begin
  Result := 0;
  if (Video = nil) or (Video^.Object_ = nil) or (Video^.UserData = nil) then Exit;
  try
    Result := TMentalSession(Video^.UserData).Render(Video);
  except
    on E: Exception do OutputDebugString(PWideChar('SYNC_MentalFX render: ' + E.Message));
  end;
end;

// オブジェクト専用の描画資源を作成し、対応する破棄コールバックまで保持する。
function CreateEffect(EffectID: Int64): Pointer; cdecl;
begin
  Result := nil;
  try
    Result := TMentalSession.Create;
  except
    // 確保できない場合はホストにnilを返す。
  end;
end;

// 作成時に返したUserDataを受け取り、オブジェクト専用の描画資源を解放する。
procedure DestroyEffect(EffectID: Int64; UserData: Pointer); cdecl;
begin
  try
    TMentalSession(UserData).Free;
  except
    // DLL境界へ例外を伝播させない。
  end;
end;

function GetMentalFXFilterTable: PFILTER_PLUGIN_TABLE;
begin
  if not TableInitialized then
  begin
    SetupPluginTable(FILTER_FLAG_VIDEO or FILTER_FLAG_INPUT or FILTER_FLAG_USERDATA,
      '心理演出', 'SYNC', '心理演出 / SYNC_MentalFX v1.0.1', ProcVideo, nil);
    RegisterMentalFXParameters;
    GetPluginTable^.Func_Create := CreateEffect;
    GetPluginTable^.Func_Destroy := DestroyEffect;
    TableInitialized := True;
  end;
  Result := GetPluginTable;
end;

end.
