unit MentalFX_Raster;

// Copyright (c) 2026 VRAMの魔術師
// SPDX-License-Identifier: GPL-3.0-only
// 鋭い図形と柔らかな光を同じ非乗算RGBAバッファへ描く。作業領域はインスタンス所有。

interface

uses System.Types, AviUtl2FilterTypes, MentalFX_Settings;

type
  TRGB = record
    R, G, B: Byte;
  end;

  TScalarRamp = array[Byte] of TPIXEL_RGBA;

  TMentalRaster = class
  private
    FWidth, FHeight: Integer;
    FPixels: array of TPIXEL_RGBA;
    FCoverage, FHoriz: array of Single;
    FFieldColumns: array of Integer;
    procedure BlendAt(Index: Integer; const Color: TRGB; Alpha: Double); inline;
  public
    // 正の画像サイズ（px）で作業領域を確保し、出力を透明に初期化する。
    procedure BeginFrame(Width, Height: Integer);
    // 非乗算RGBAの先頭を返す。次のBeginFrameまで借用でき、呼出側は解放しない。
    function Buffer: PPIXEL_RGBA;
    // 基準色から明部・暗部を生成し、画像の全面を描く。
    procedure Backdrop(const Color: TRGB; Form: TBackgroundForm;
      CX, CY, Time: Double; Alternate: Boolean);
    // ポリゴンは頂点順に指定する。自己交差した場合は偶奇規則で塗る。
    procedure Polygon(const Points: array of TPointF; const Color: TRGB; Alpha: Double);
    // 各軸2点以上の濃度格子（行優先、値0..1）を補間し、RampとOpacityで画像へ合成する。
    procedure PaintScalarField(const Field: array of Single; Columns, Rows: Integer;
      const Ramp: TScalarRamp; Opacity: Double);
    // Inner=0で楕円、0<Inner<1で輪郭。Softnessは境界のぼかしを表す比率。
    procedure Oval(X, Y, RX, RY, Inner, Softness: Double; const Color: TRGB; Alpha: Double);
    // 端点と半幅をpxで指定し、線を現在の画像に合成する。
    procedure Stroke(X1, Y1, X2, Y2, Radius: Double; const Color: TRGB; Alpha: Double);
    // 端点と半径をpxで指定し、中心線から外へ滑らかに減衰する光を合成する。
    procedure GlowStroke(X1, Y1, X2, Y2, Radius: Double; const Color: TRGB; Alpha: Double);
    // 合成済みの画像全体をフェードさせる。透明ピクセルのRGBも消去する。
    procedure Fade(Value: Double);
    property Width: Integer read FWidth;
    property Height: Integer read FHeight;
  end;

// 16進RRGGBBを描画用の色へ変換する。Tintの混合比は0..1。
function RGB(Value: Cardinal): TRGB;
function Tint(const A, B: TRGB; Amount: Double): TRGB;

implementation

uses System.Math, MentalFX_Math;

function RGB(Value: Cardinal): TRGB;
begin
  Result.R := (Value shr 16) and 255;
  Result.G := (Value shr 8) and 255;
  Result.B := Value and 255;
end;

function Tint(const A, B: TRGB; Amount: Double): TRGB;
begin
  Result.R := Round(Mix(A.R, B.R, Amount));
  Result.G := Round(Mix(A.G, B.G, Amount));
  Result.B := Round(Mix(A.B, B.B, Amount));
end;

procedure TMentalRaster.BeginFrame(Width, Height: Integer);
begin
  FWidth := Width;
  FHeight := Height;
  SetLength(FPixels, Width*Height);
  SetLength(FCoverage, Width);
  SetLength(FHoriz, Width);
  FillChar(FPixels[0], Length(FPixels)*SizeOf(TPIXEL_RGBA), 0);
end;

function TMentalRaster.Buffer: PPIXEL_RGBA;
begin
  Result := @FPixels[0];
end;

procedure TMentalRaster.BlendAt(Index: Integer; const Color: TRGB; Alpha: Double);
var
  Pixel: PPIXEL_RGBA;
  Back, OutAlpha, Weight: Double;
begin
  if Alpha < 0.5/255 then Exit;
  Pixel := @FPixels[Index];
  if (Pixel^.A = 0) or (Alpha >= 1) then
  begin
    Pixel^.R := Color.R;
    Pixel^.G := Color.G;
    Pixel^.B := Color.B;
    Pixel^.A := Round(Min(1.0, Alpha)*255);
    Exit;
  end;
  Back := Pixel^.A*(1-Alpha);
  OutAlpha := Alpha*255 + Back;
  Weight := Alpha*255/OutAlpha;
  Pixel^.R := Round(Pixel^.R + (Color.R-Pixel^.R)*Weight);
  Pixel^.G := Round(Pixel^.G + (Color.G-Pixel^.G)*Weight);
  Pixel^.B := Round(Pixel^.B + (Color.B-Pixel^.B)*Weight);
  Pixel^.A := Round(OutAlpha);
end;

procedure TMentalRaster.Backdrop(const Color: TRGB; Form: TBackgroundForm;
  CX, CY, Time: Double; Alternate: Boolean);
var
  Table: array[0..255] of TPIXEL_RGBA;
  X, Y, I, Level: Integer;
  NX, NY, VX, VY, Haze, Lift, Shade, Light, U, T, RowBase, RowGain, Shift: Double;
  Dark, Bright, C: TRGB;
  Pixel: PPIXEL_RGBA;
begin
  Light := (0.24*Color.R + 0.68*Color.G + 0.08*Color.B)/255;
  Dark := Tint(Color, RGB($110C23), Mix(0.73, 0.26, Light));
  Bright := Tint(Color, RGB($FFFAF2), Mix(0.15, 0.72, Light));
  if Alternate then
  begin
    Dark := Tint(Dark, RGB($18152D), 0.15);
    Bright := Tint(Bright, RGB($FFEBE0), 0.10);
  end;
  for I := 0 to High(Table) do
  begin
    if I < 125 then C := Tint(Dark, Color, I/125)
    else C := Tint(Color, Bright, (I-125)/130);
    Table[I].R := C.R;
    Table[I].G := C.G;
    Table[I].B := C.B;
    Table[I].A := 255;
  end;
  // 中心が表示領域の外でも基準色から外れた値にならない。
  VX := 2.0/FWidth;
  VY := 2.0/FHeight;
  Haze := 0.06*Sin(Time*0.74);
  Shift := 0;
  if Alternate then Shift := 0.20;
  for X := 0 to FWidth-1 do
  begin
    NX := (X+0.5-CX)*VX;
    if Form = bfDiagonal then FHoriz[X] := NX
    else FHoriz[X] := Sqr(NX+Shift)*0.50;
  end;
  Pixel := @FPixels[0];
  for Y := 0 to FHeight-1 do
  begin
    NY := (Y+0.5-CY)*VY;
    U := (Y+0.5)/FHeight;
    Lift := Sqr(NY+Shift)*0.52;
    RowBase := 0.97-Lift;
    RowGain := 0.94;
    case Form of
      bfMist:
        begin
          RowBase := 0.79-Lift*0.30+0.10*Sin(U*8+Haze*10);
          RowGain := 0.48;
        end;
      bfCanopy:
        begin
          RowBase := 0.19+0.68*Smooth(0.04, 0.92, U);
          RowGain := 0.43;
        end;
      bfFloor:
        begin
          RowBase := 0.84-0.66*Smooth(0.23, 1, U);
          RowGain := 0.46;
        end;
      bfTunnel:
        begin
          RowBase := 0.87-Lift*1.28;
          RowGain := 1.23;
        end;
      bfDiagonal:
        RowBase := NY*0.89+Shift;
    end;
    if Form = bfDiagonal then
      for X := 0 to FWidth-1 do
      begin
        T := FHoriz[X]+RowBase;
        Level := Round(255*Sat(0.75-Sqr(T)*0.40+Haze));
        Pixel^ := Table[Level];
        Inc(Pixel);
      end
    else
    begin
      Shade := RowBase+Haze;
      for X := 0 to FWidth-1 do
      begin
        Level := Round(255*Sat(Shade-FHoriz[X]*RowGain));
        Pixel^ := Table[Level];
        Inc(Pixel);
      end;
    end;
  end;
end;

procedure TMentalRaster.Polygon(const Points: array of TPointF; const Color: TRGB;
  Alpha: Double);
var
  Intersections: array[0..111] of Double;
  I, J, K, Count, Sample, X, Y, L, R, T, B, First, Last, RowLeft, RowRight: Integer;
  MinX, MaxX, MinY, MaxY, ScanY, Edge, A, Z: Double;
  P, Q: TPointF;
begin
  if (Length(Points) < 3) or (Length(Points) > Length(Intersections)) or (Alpha <= 0) then Exit;
  MinX := Points[0].X;
  MaxX := MinX;
  MinY := Points[0].Y;
  MaxY := MinY;
  for I := 1 to High(Points) do
  begin
    MinX := Min(MinX, Points[I].X);
    MaxX := Max(MaxX, Points[I].X);
    MinY := Min(MinY, Points[I].Y);
    MaxY := Max(MaxY, Points[I].Y);
  end;
  L := Max(0, Floor(MinX));
  R := Min(FWidth-1, Ceil(MaxX)-1);
  T := Max(0, Floor(MinY));
  B := Min(FHeight-1, Ceil(MaxY)-1);
  if (L > R) or (T > B) then Exit;
  for Y := T to B do
  begin
    RowLeft := R+1;
    RowRight := L-1;
    for Sample := 0 to 1 do
    begin
      ScanY := Y+0.25+Sample*0.5;
      Count := 0;
      Q := Points[High(Points)];
      for I := 0 to High(Points) do
      begin
        P := Points[I];
        if (P.Y > ScanY) <> (Q.Y > ScanY) then
        begin
          Edge := P.X+(ScanY-P.Y)*(Q.X-P.X)/(Q.Y-P.Y);
          J := Count;
          while (J > 0) and (Intersections[J-1] > Edge) do
          begin
            Intersections[J] := Intersections[J-1];
            Dec(J);
          end;
          Intersections[J] := Edge;
          Inc(Count);
        end;
        Q := P;
      end;
      for K := 0 to Count div 2-1 do
      begin
        A := Max(0.0, Intersections[K*2]);
        Z := Min(Double(FWidth), Intersections[K*2+1]);
        if A >= Z then Continue;
        First := Floor(A);
        Last := Ceil(Z)-1;
        // 行内で実際に使う範囲だけを初期化する。
        if RowLeft > RowRight then
          FillChar(FCoverage[First], (Last-First+1)*SizeOf(Single), 0)
        else
        begin
          if First < RowLeft then FillChar(FCoverage[First], (RowLeft-First)*SizeOf(Single), 0);
          if Last > RowRight then FillChar(FCoverage[RowRight+1], (Last-RowRight)*SizeOf(Single), 0);
        end;
        RowLeft := Min(RowLeft, First);
        RowRight := Max(RowRight, Last);
        for X := First to Last do
          FCoverage[X] := FCoverage[X] + 0.5*(Min(Z, X+1.0)-Max(A, Double(X)));
      end;
    end;
    for X := RowLeft to RowRight do BlendAt(Y*FWidth+X, Color, FCoverage[X]*Alpha);
  end;
end;

procedure TMentalRaster.PaintScalarField(const Field: array of Single; Columns, Rows: Integer;
  const Ramp: TScalarRamp; Opacity: Double);
var
  X, Y, Column, Row, Above, Below, Index, Level: Integer;
  StepX, StepY, Coord, WeightY, WeightX, Low, High: Single;
  Color: TRGB;
  Pixel: TPIXEL_RGBA;
begin
  SetLength(FFieldColumns,FWidth);
  StepX := (Columns-1)/FWidth;
  StepY := (Rows-1)/FHeight;
  for X := 0 to FWidth-1 do
  begin
    Coord := (X+0.5)*StepX;
    FFieldColumns[X] := Min(Columns-2,Trunc(Coord));
    FHoriz[X] := Coord-FFieldColumns[X];
  end;
  Index := 0;
  for Y := 0 to FHeight-1 do
  begin
    Coord := (Y+0.5)*StepY;
    Row := Min(Rows-2,Trunc(Coord));
    WeightY := Coord-Row;
    Above := Row*Columns;
    Below := Above+Columns;
    for X := 0 to FWidth-1 do
    begin
      Column := FFieldColumns[X];
      WeightX := FHoriz[X];
      Low := Field[Above+Column]+(Field[Above+Column+1]-Field[Above+Column])*WeightX;
      High := Field[Below+Column]+(Field[Below+Column+1]-Field[Below+Column])*WeightX;
      Level := Round(255*(Low+(High-Low)*WeightY));
      Pixel := Ramp[Level];
      if Pixel.A <> 0 then
        if (Pixel.A = 255) and (Opacity = 1) then FPixels[Index] := Pixel
        else
        begin
          Color.R := Pixel.R;
          Color.G := Pixel.G;
          Color.B := Pixel.B;
          BlendAt(Index,Color,Opacity*Pixel.A/255);
        end;
      Inc(Index);
    end;
  end;
end;

procedure TMentalRaster.Oval(X, Y, RX, RY, Inner, Softness: Double; const Color: TRGB; Alpha: Double);
var
  PY, Left, Right, Top, Bottom: Integer;
  DY, Edge, Bound, OuterSqr, HoleSqr, Span, InvRX, InvRY, Ramp: Double;

  procedure DrawSpan(First, Last: Integer);
  var
    PX, Row: Integer;
    D, DX, OuterCover, InnerCover, U: Double;
  begin
    Row := PY*FWidth;
    for PX := First to Last do
    begin
      DX := (PX+0.5-X)*InvRX;
      D := Sqrt(DX*DX+DY);
      U := Sat((Bound-D)*Ramp);
      OuterCover := U*U*(3-2*U);
      InnerCover := 1;
      if Inner > 0 then
      begin
        U := Sat((D-Edge)*Ramp);
        InnerCover := U*U*(3-2*U);
      end;
      BlendAt(Row+PX, Color, Alpha*OuterCover*InnerCover);
    end;
  end;

begin
  if (RX <= 0) or (RY <= 0) or (Alpha <= 0) then Exit;
  Softness := Max(Softness, 0.53/Min(RX, RY));
  Bound := 1+Softness;
  Edge := Inner-Softness;
  Ramp := 0.5/Softness;
  OuterSqr := Sqr(Bound);
  HoleSqr := Sqr(Max(0.0,Edge));
  InvRX := 1/RX;
  InvRY := 1/RY;
  Top := Max(0, Floor(Y-RY*Bound));
  Bottom := Min(FHeight-1, Ceil(Y+RY*Bound)-1);
  for PY := Top to Bottom do
  begin
    DY := Sqr((PY+0.5-Y)*InvRY);
    if DY >= OuterSqr then Continue;
    Span := RX*Sqrt(OuterSqr-DY);
    Left := Max(0, Ceil(X-Span-0.5));
    Right := Min(FWidth-1, Floor(X+Span-0.5));
    if DY < HoleSqr then
    begin
      // 輪郭の内側を飛ばし、輪の太さに比例する範囲だけを合成する。
      Span := RX*Sqrt(HoleSqr-DY);
      DrawSpan(Left,Min(Right,Floor(X-Span-0.5)));
      DrawSpan(Max(Left,Ceil(X+Span-0.5)),Right);
    end
    else DrawSpan(Left,Right);
  end;
end;

procedure TMentalRaster.Stroke(X1, Y1, X2, Y2, Radius: Double; const Color: TRGB; Alpha: Double);
var
  VX, VY, D, DX, DY: Double;
begin
  if (Radius <= 0) or (Alpha <= 0) then Exit;
  DX := X2-X1;
  DY := Y2-Y1;
  D := Sqrt(DX*DX+DY*DY);
  if D < 0.5 then
  begin
    Oval(X1, Y1, Radius, Radius, 0, 0.10, Color, Alpha);
    Exit;
  end;
  VX := DY*Radius/D;
  VY := -DX*Radius/D;
  Polygon([PointF(X1+VX,Y1+VY), PointF(X2+VX,Y2+VY),
    PointF(X2-VX,Y2-VY), PointF(X1-VX,Y1-VY)], Color, Alpha);
end;

procedure TMentalRaster.GlowStroke(X1, Y1, X2, Y2, Radius: Double;
  const Color: TRGB; Alpha: Double);
var
  X, Y, L, R, T, B, Row: Integer;
  DX, DY, InvLengthSquared, InvRadiusSquared, PX, PY, U, Coverage: Double;
begin
  if (Radius <= 0) or (Alpha <= 0) then Exit;
  L := Max(0,Floor(Min(X1,X2)-Radius));
  R := Min(FWidth-1,Ceil(Max(X1,X2)+Radius)-1);
  T := Max(0,Floor(Min(Y1,Y2)-Radius));
  B := Min(FHeight-1,Ceil(Max(Y1,Y2)+Radius)-1);
  if (L > R) or (T > B) then Exit;

  DX := X2-X1;
  DY := Y2-Y1;
  InvLengthSquared := 1/Max(1E-9,Sqr(DX)+Sqr(DY));
  InvRadiusSquared := 1/Sqr(Radius);
  for Y := T to B do
  begin
    Row := Y*FWidth;
    PY := Y+0.5-Y1;
    for X := L to R do
    begin
      PX := X+0.5-X1;
      U := Sat((PX*DX+PY*DY)*InvLengthSquared);
      Coverage := 1-(Sqr(PX-U*DX)+Sqr(PY-U*DY))*InvRadiusSquared;
      if Coverage > 0 then BlendAt(Row+X,Color,Alpha*Sqr(Coverage));
    end;
  end;
end;

procedure TMentalRaster.Fade(Value: Double);
var
  I: Integer;
  LUT: array[Byte] of Byte;
begin
  if Value >= 1 then Exit;
  for I := 0 to High(LUT) do LUT[I] := Round(I*Sat(Value));
  for I := 0 to High(FPixels) do
  begin
    FPixels[I].A := LUT[FPixels[I].A];
    if FPixels[I].A = 0 then FillChar(FPixels[I], SizeOf(TPIXEL_RGBA), 0);
  end;
end;

end.
