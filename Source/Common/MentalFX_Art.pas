unit MentalFX_Art;

// Copyright (c) 2026 VRAMの魔術師
// SPDX-License-Identifier: GPL-3.0-only
// フレーム内の座標、漫画調の線・シンボル・曲線を共有する。

interface

uses System.Types, MentalFX_Settings, MentalFX_Raster;

const
  TURN = 2*Pi;

type
  TMentalArt = record
    // Canvasは1フレーム中だけ借用する。座標と距離はpx、Timeは速度調整済みの秒、Beatは0..1。
    Canvas: TMentalRaster;
    Mood: TMentalMood;
    Alternate: Boolean;
    X, Y, W, H, UnitSize, Reach, Time, Beat, Power, Density: Double;
    Ink, Accent, Paper: TRGB;
    Seed: Integer;
    // シードは状態・パターンに固定し、呼び出し順や再生履歴に依存しない。
    function Rnd(Index, Channel: Integer): Double;
    // 初期個数に密度を掛け、描画する要素数を返す。
    function Count(Base: Integer): Integer;
    // 540px基準の線幅と0..1の不透明度を、サイズと演出の強さに合わせて返す。
    function Width(Value: Double): Double;
    function Alpha(Value: Double): Double;
    // 角度はラジアン。EdgePointは短辺に対する比率で画面中央の空間を空ける。
    function Around(Angle, Radius: Double): TPointF;
    function EdgePoint(Index: Integer; BreathingRoom: Double): TPointF;
    // 補助図形は現在のCanvasに合成する。Weightは540px基準の太さ、Opacityは0..1。
    procedure Line(const A, B: TPointF; Weight: Double; const Color: TRGB; Opacity: Double);
    procedure Needle(const Tip, Tail: TPointF; Weight: Double; const Color: TRGB; Opacity: Double);
    procedure Ring(CX, CY, RX, RY, Weight: Double; const Color: TRGB; Opacity: Double);
    // シンボルの座標と半径はpx、配置角はラジアン。輪郭の内側を塗って合成する。
    procedure Glint(CX, CY, Radius, Angle: Double; const Color: TRGB; Opacity: Double);
    procedure Star(CX, CY, Radius, Angle: Double; const Color: TRGB; Opacity: Double);
    procedure Rosette(CX, CY, Radius, Angle: Double; const Color: TRGB; Opacity: Double);
    procedure Heart(CX, CY, Radius, Tilt: Double; const Color: TRGB; Opacity: Double);
    // Turnsの符号で巻き方向を選び、Warpで半径の揺らぎを加えて合成する。
    procedure Swirl(CX, CY, Radius, Angle, Turns, Weight, Warp: Double;
      const Color: TRGB; Opacity: Double);
  end;

// 画像座標の原点・角度（ラジアン）・距離（px）から端点を返す。
function Polar(X, Y, Angle, Radius: Double): TPointF;

implementation

uses System.Math, MentalFX_Math;

function Polar(X, Y, Angle, Radius: Double): TPointF;
begin
  Result := PointF(X+Cos(Angle)*Radius, Y+Sin(Angle)*Radius);
end;

function TMentalArt.Rnd(Index, Channel: Integer): Double;
begin
  Result := Random01(Index, Channel, Seed);
end;

function TMentalArt.Count(Base: Integer): Integer;
begin
  Result := Round(Base*Density);
end;

function TMentalArt.Width(Value: Double): Double;
begin
  Result := Max(0.44, UnitSize*Value*(0.70+0.30*Power));
end;

function TMentalArt.Alpha(Value: Double): Double;
begin
  Result := Sat(Value*Power);
end;

function TMentalArt.Around(Angle, Radius: Double): TPointF;
begin
  Result := Polar(X, Y, Angle, Radius);
end;

function TMentalArt.EdgePoint(Index: Integer; BreathingRoom: Double): TPointF;
var
  U, V, DX, DY, D, Separation: Double;
begin
  U := Rnd(Index, 5);
  V := Rnd(Index, 6);
  DX := U*W-X;
  DY := V*H-Y;
  D := Sqrt(DX*DX+DY*DY);
  Separation := Min(W,H)*BreathingRoom;
  if D < 0.01 then Exit(PointF(X+Separation,Y));
  if D < Separation then
  begin
    DX := DX*Separation/D;
    DY := DY*Separation/D;
  end;
  Result := PointF(X+DX, Y+DY);
end;

procedure TMentalArt.Line(const A, B: TPointF; Weight: Double; const Color: TRGB; Opacity: Double);
begin
  Canvas.Stroke(A.X,A.Y,B.X,B.Y,Width(Weight),Color,Alpha(Opacity));
end;

procedure TMentalArt.Needle(const Tip, Tail: TPointF; Weight: Double; const Color: TRGB;
  Opacity: Double);
var
  DX, DY, D, S: Double;
begin
  DX := Tail.X-Tip.X;
  DY := Tail.Y-Tip.Y;
  D := Sqrt(DX*DX+DY*DY);
  if D < 0.5 then Exit;
  S := Width(Weight)/D;
  Canvas.Polygon([Tip, PointF(Tail.X-DY*S,Tail.Y+DX*S),
    PointF(Tail.X+DY*S,Tail.Y-DX*S)],Color,Alpha(Opacity));
end;

procedure TMentalArt.Ring(CX, CY, RX, RY, Weight: Double; const Color: TRGB; Opacity: Double);
begin
  if Min(RX,RY) < 0.5 then Exit;
  Canvas.Oval(CX,CY,RX,RY,Max(0.1,1-Width(Weight)/Min(RX,RY)),
    0.42/Min(RX,RY),Color,Alpha(Opacity));
end;

procedure TMentalArt.Glint(CX, CY, Radius, Angle: Double; const Color: TRGB; Opacity: Double);
var
  Points: array[0..7] of TPointF;
  I: Integer;
  R: Double;
begin
  for I := 0 to High(Points) do
  begin
    if Odd(I) then R := Radius*0.22
    else if I mod 4 = 0 then R := Radius
    else R := Radius*0.66;
    Points[I] := Polar(CX,CY,Angle+I*Pi/4,R);
  end;
  Canvas.Polygon(Points,Color,Alpha(Opacity));
end;

procedure TMentalArt.Star(CX, CY, Radius, Angle: Double; const Color: TRGB; Opacity: Double);
var
  Points: array[0..9] of TPointF;
  I: Integer;
  R: Double;
begin
  for I := 0 to High(Points) do
  begin
    R := Radius;
    if Odd(I) then R := Radius*0.45;
    Points[I] := Polar(CX,CY,Angle+I*Pi/5,R);
  end;
  Canvas.Polygon(Points,Color,Alpha(Opacity));
end;

procedure TMentalArt.Rosette(CX, CY, Radius, Angle: Double; const Color: TRGB; Opacity: Double);
var
  I, J: Integer;
  T: Double;
  P: TPointF;
  Points: array[0..39] of TPointF;
begin
  for I := 0 to High(Points) do
  begin
    T := I*TURN/Length(Points);
    Points[I] := Polar(CX,CY,Angle+T,Radius*(0.72+0.28*Cos(5*T)));
  end;
  Canvas.Polygon(Points,Color,Alpha(Opacity));
  Canvas.Oval(CX,CY,Radius*0.24,Radius*0.24,0,0.09,Accent,Alpha(Opacity));
  for J := 0 to 4 do
  begin
    P := Polar(CX,CY,Angle+J*TURN/5,Radius*0.36);
    Canvas.Oval(P.X,P.Y,Radius*0.068,Radius*0.068,0,0.10,Paper,Alpha(Opacity*0.84));
  end;
end;

procedure TMentalArt.Heart(CX, CY, Radius, Tilt: Double; const Color: TRGB; Opacity: Double);
var
  Points: array[0..31] of TPointF;
  I: Integer;
  T, U, V, S, C: Double;
begin
  SinCos(Tilt,S,C);
  for I := 0 to High(Points) do
  begin
    T := I*TURN/Length(Points);
    U := Sqr(Sin(T))*Sin(T);
    V := -(13*Cos(T)-5*Cos(2*T)-2*Cos(3*T)-Cos(4*T)+2)/16;
    Points[I] := PointF(CX+Radius*(U*C-V*S),CY+Radius*(U*S+V*C));
  end;
  Canvas.Polygon(Points,Color,Alpha(Opacity));
end;

procedure TMentalArt.Swirl(CX, CY, Radius, Angle, Turns, Weight, Warp: Double;
  const Color: TRGB; Opacity: Double);
const
  STEPS = 54;
var
  Spine: array[0..STEPS] of TPointF;
  Outline: array[0..(STEPS+1)*2-1] of TPointF;
  I: Integer;
  U, R, A, Wave, DX, DY, W: Double;
  P, Q: TPointF;
begin
  for I := 0 to STEPS do
  begin
    U := I/STEPS;
    A := Angle+U*TURN*Turns;
    Wave := 1+Warp*(0.55*Sin(5*A+Time*2)+0.45*Cos(9*A-Time));
    R := Radius*(0.09+0.91*U)*Wave;
    Spine[I] := Polar(CX,CY,A,R);
  end;
  // 線分ごとの重ね塗りによる継ぎ目を避け、両側の輪郭を一度に塗る。
  for I := 0 to STEPS do
  begin
    U := I/STEPS;
    P := Spine[Max(0,I-1)];
    Q := Spine[Min(STEPS,I+1)];
    DX := Q.X-P.X;
    DY := Q.Y-P.Y;
    W := Width(Weight)*(0.24+U*0.76)*(1-Smooth(0.80,1.02,U))/
      Max(0.001,Sqrt(DX*DX+DY*DY));
    P := Spine[I];
    Outline[I] := PointF(P.X-DY*W,P.Y+DX*W);
    Outline[High(Outline)-I] := PointF(P.X+DY*W,P.Y-DX*W);
  end;
  Canvas.Polygon(Outline,Color,Alpha(Opacity));
end;

end.
