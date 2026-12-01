unit MentalFX_Renderer;

// Copyright (c) 2026 VRAMの魔術師
// SPDX-License-Identifier: GPL-3.0-only
// オブジェクト内の時刻と設定だけから1フレームを描く。

interface

uses MentalFX_Raster, MentalFX_Settings;

// 透明に初期化したCanvasへ1フレームを合成する。Frameは0始まり、時刻値は秒。
// 前後フレームのデータを保持せず、同一の設定と時刻から同じ画像を生成する。
procedure RenderMentalFrame(Canvas: TMentalRaster; const Settings: TMentalSettings;
  Frame, FrameTotal: Integer; Time, TimeTotal, FrameSeconds: Double);

implementation

uses System.Math, MentalFX_Math, MentalFX_Art, MentalFX_Expressive, MentalFX_Dramatic;

function PaletteColor(Value, Automatic: Cardinal): TRGB;
begin
  if Value = MENTAL_AUTO_COLOR then Result := RGB(Automatic)
  else Result := RGB(Value);
end;

function FrameEnvelope(Mood: TMentalMood; Elapsed, Remaining, Span, Step: Double): Double;
var
  Attack, ReleaseTime: Double;
begin
  if Span <= Step*1.01 then Exit(1);
  if Mood in [mmSurprise,mmShock] then
  begin
    ReleaseTime := Max(Step, Min(0.30, Span*0.28));
    Exit(Smooth(0, ReleaseTime, Remaining));
  end;
  Attack := Max(Step, Min(0.24, Span*0.29));
  ReleaseTime := Max(Step, Min(0.38, Span*0.39));
  Result := Smooth(0, Attack, Elapsed)*Smooth(0, ReleaseTime, Remaining);
end;

procedure RenderMentalFrame(Canvas: TMentalRaster; const Settings: TMentalSettings;
  Frame, FrameTotal: Integer; Time, TimeTotal, FrameSeconds: Double);
var
  A: TMentalArt;
  Palette: TMentalPalette;
  Base: TRGB;
  Span, Elapsed, Remaining, Fade, Motion, BackgroundTime: Double;
begin
  if IsNan(Time) or IsInfinite(Time) then Time := 0;
  Elapsed := EnsureRange(Time, 0.0, 864000.0);
  if FrameTotal > 0 then
  begin
    Span := (FrameTotal-1)*FrameSeconds;
    Elapsed := EnsureRange(Frame,0,FrameTotal-1)*FrameSeconds;
  end
  else if not IsNan(TimeTotal) and not IsInfinite(TimeTotal) and (TimeTotal > 0) then
  begin
    Span := Max(0.0, TimeTotal-FrameSeconds);
    Elapsed := Min(Elapsed,Span);
  end
  else
    Span := Elapsed+0.38;
  Remaining := Span-Elapsed;
  Fade := FrameEnvelope(Settings.Mood,Elapsed,Remaining,Span,FrameSeconds);
  if Fade <= 0 then Exit;

  // オブジェクトとシーンの位置はAviUtl2側で扱い、ここでは画像内の相対位置を扱う。
  A.Canvas := Canvas;
  A.Mood := Settings.Mood;
  A.Alternate := Settings.Pattern = 2;
  A.W := Canvas.Width;
  A.H := Canvas.Height;
  A.X := A.W/2+Settings.CenterX;
  A.Y := A.H/2+Settings.CenterY;
  A.UnitSize := Min(A.W,A.H)/540;
  A.Reach := Hypot(Max(Abs(A.X),Abs(A.W-A.X)),Max(Abs(A.Y),Abs(A.H-A.Y)))*1.14;
  Motion := EnsureRange(Time, 0.0, 864000.0);
  // 時刻を持たないホスト呼出しでもフレーム番号から動かす。
  if (Motion = 0) and (Frame > 0) then Motion := Elapsed;
  A.Time := Motion*Settings.Speed;
  A.Beat := Sat(Elapsed/Max(FrameSeconds,Span)*Settings.Speed);
  A.Power := Settings.Strength;
  A.Density := Settings.Density;
  A.Seed := 3209+Ord(A.Mood)*97+Settings.Pattern*271;

  Palette := MENTAL_PALETTES[A.Mood];
  Base := PaletteColor(Settings.BackgroundColor,Palette.Background);
  A.Ink := PaletteColor(Settings.Color1,Palette.Ink);
  A.Accent := PaletteColor(Settings.Color2,Palette.Accent);
  A.Paper := Tint(A.Accent,RGB($FFF9F4),0.66);
  if Settings.ShowBackground then
  begin
    BackgroundTime := A.Time;
    if A.Mood in [mmSurprise,mmShock] then BackgroundTime := 0;
    Canvas.Backdrop(Base,Palette.Form,A.X,A.Y,BackgroundTime,A.Alternate);
  end;
  if (A.Power > 0) and (A.Density > 0) then
  begin
    case A.Mood of
      mmJoy, mmHappiness, mmRelief, mmFlutter, mmLonging, mmExcitement,
      mmSurprise, mmResolve, mmApathy, mmStunned: DrawExpressive(A);
    else
      DrawDramatic(A);
    end;
  end;
  Canvas.Fade(Fade);
end;

end.
