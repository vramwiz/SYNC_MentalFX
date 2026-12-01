unit MentalFX_Parameters;

// Copyright (c) 2026 VRAMの魔術師
// SPDX-License-Identifier: GPL-3.0-only
// AviUtl2標準項目を登録し、描画用の値をコールバック内で読み取る。

interface

uses MentalFX_Settings;

// DLLが保持する設定項目を登録テーブルへ一度追加する。
procedure RegisterMentalFXParameters;
// 現在の項目値を有限な範囲に制限して返す。保存値には書き込まない。
function ReadMentalSettings: TMentalSettings;

implementation

uses System.Math, AviUtl2FilterTypes, PluginFilterTable;

var
  MoodItem: TFILTER_ITEM_SELECT;
  MoodOptions: array[0..Ord(High(TMentalMood))+1] of TFILTER_ITEM_SELECT_ITEM;
  PatternItem, CenterX, CenterY, Strength, Density, Speed: TFILTER_ITEM_TRACK;
  BackgroundItem: TFILTER_ITEM_CHECK;
  BackgroundColor, Color1, Color2: TFILTER_ITEM_COLOR;

procedure RegisterMentalFXParameters;
var
  Mood: TMentalMood;
begin
  for Mood := Low(TMentalMood) to High(TMentalMood) do
  begin
    MoodOptions[Ord(Mood)].Name := MENTAL_NAMES[Mood];
    MoodOptions[Ord(Mood)].Value := Ord(Mood);
  end;
  AddSelect(MoodItem, '心理状態', Ord(mmJoy), @MoodOptions[0]);
  AddTrack(PatternItem, '演出パターン', 1, 1, MENTAL_PATTERN_COUNT, 1);
  AddCheck(BackgroundItem, '背景表示', 1);
  AddColor(BackgroundColor, '背景基準色', $80, $80, $80);
  AddColor(Color1, '色1', $80, $80, $80);
  AddColor(Color2, '色2', $80, $80, $80);
  AddTrack(CenterX, '演出中心X', 0, -8192, 8192, 1);
  AddTrack(CenterY, '演出中心Y', 0, -8192, 8192, 1);
  AddTrack(Strength, '強さ', 100, 0, 200, 1);
  AddTrack(Density, '密度', 100, 0, 200, 1);
  AddTrack(Speed, '速度', 100, 0, 300, 1);
end;

function ReadTrack(const Track: TFILTER_ITEM_TRACK; Fallback: Double): Double;
begin
  Result := Track.Value;
  if IsNan(Result) or IsInfinite(Result) then Result := Fallback;
  Result := EnsureRange(Result, Track.S, Track.E);
end;

function ReadColor(const Item: TFILTER_ITEM_COLOR): Cardinal;
begin
  Result := (Cardinal(Item.R) shl 16) or (Cardinal(Item.G) shl 8) or Item.B;
end;

function ReadMentalSettings: TMentalSettings;
begin
  Result.Mood := TMentalMood(EnsureRange(MoodItem.Value, 0, Ord(High(TMentalMood))));
  Result.Pattern := Round(ReadTrack(PatternItem, 1));
  Result.ShowBackground := BackgroundItem.Value <> 0;
  Result.BackgroundColor := ReadColor(BackgroundColor);
  Result.Color1 := ReadColor(Color1);
  Result.Color2 := ReadColor(Color2);
  Result.CenterX := ReadTrack(CenterX, 0);
  Result.CenterY := ReadTrack(CenterY, 0);
  Result.Strength := ReadTrack(Strength, 100) / 100;
  Result.Density := ReadTrack(Density, 100) / 100;
  Result.Speed := ReadTrack(Speed, 100) / 100;
end;

end.
