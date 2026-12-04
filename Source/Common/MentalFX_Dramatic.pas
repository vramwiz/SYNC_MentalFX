unit MentalFX_Dramatic;

// Copyright (c) 2026 VRAMの魔術師
// SPDX-License-Identifier: GPL-3.0-only
// 炎・雷・陰影・渦・線を用いる心理状態を、時刻から直接描画する。

interface

uses MentalFX_Art;

// 担当する心理状態のモチーフをフレームへ合成する。
procedure DrawDramatic(const A: TMentalArt);

implementation

uses System.Math, System.Types, MentalFX_Settings, MentalFX_Raster, MentalFX_Math;

procedure BuildFireRamp(const A: TMentalArt; out Ramp: TScalarRamp);
const
  THRESHOLDS: array[0..5] of Double = (0.0,0.14,0.31,0.58,0.78,0.98);
var
  Colors: array[0..5] of TRGB;
  I, Band: Integer;
  Heat: Double;
  C: TRGB;
begin
  Colors[0] := RGB($14060C);
  Colors[1] := Tint(Colors[0],A.Ink,0.44);
  Colors[2] := A.Ink;
  Colors[3] := Tint(A.Ink,A.Accent,0.58);
  Colors[4] := A.Accent;
  Colors[5] := Tint(A.Accent,RGB($FFFEEF),0.94);
  Band := 0;
  for I := 0 to High(Ramp) do
  begin
    Heat := I/255;
    while (Band < High(THRESHOLDS)-1) and (Heat > THRESHOLDS[Band+1]) do Inc(Band);
    C := Tint(Colors[Band],Colors[Band+1],
      Sat((Heat-THRESHOLDS[Band])/(THRESHOLDS[Band+1]-THRESHOLDS[Band])));
    Ramp[I].R := C.R;
    Ramp[I].G := C.G;
    Ramp[I].B := C.B;
    Ramp[I].A := Round(255*Smooth(0.018,0.32,Heat));
  end;
end;

procedure PaintFire(const A: TMentalArt);
var
  Field: array of Single;
  Ramp: TScalarRamp;
  Columns, Rows, X, Y: Integer;
  U, V, Altitude, Bent, Broad, Body, Eddy, Grain, FlameHeight, Heat, BaseFade: Double;
  Frequency, FrequencyX, BoundX, BaseY, Drift, Plumes, Roll, Flecks, Flank: Double;
begin
  Columns := EnsureRange(Ceil(A.W/4)+1,2,384);
  Rows := EnsureRange(Ceil(A.H/4)+1,2,216);
  SetLength(Field,Columns*Rows);
  Frequency := Mix(0.56,1.44,A.Density*0.5);
  FrequencyX := Frequency/(Columns-1);
  BoundX := A.X/A.W;
  BaseY := A.Y/A.H+0.53;

  for Y := 0 to Rows-1 do
  begin
    V := BaseY-Y/(Rows-1);
    if (V < -0.09) or (V > 1.08) then Continue;
    BaseFade := Smooth(-0.09,0.024,V);
    Altitude := Max(0.0,V);
    Drift := Altitude*1.3-A.Time*0.58;
    Plumes := Altitude*2.35-A.Time*1.18;
    Roll := Altitude*6.3-A.Time*2.15;
    Flecks := Altitude*20-A.Time*3.9;
    for X := 0 to Columns-1 do
    begin
      U := X*FrequencyX-BoundX*Frequency;
      // 高度が上がるほど流れを曲げ、下から供給される広い火柱を細かな煙へ崩す。
      Broad := Noise(U*3.9+7,Drift,A.Seed+11)-0.5;
      Bent := U+Altitude*Broad*0.31;
      if A.Alternate then Bent := Bent+Altitude*0.18;
      Body := Noise(Bent*10.5+12,Plumes,A.Seed+29)-0.5;
      Eddy := Noise(Bent*22.5-4,Roll,A.Seed+47)-0.5;
      Grain := Noise(Bent*51+3,Flecks,A.Seed+61)-0.5;
      Flank := 0.20*Sqr(Sat(2*Abs(X/(Columns-1)-BoundX)));
      if A.Alternate then Flank := 0.09+0.11*Sin(U*19+Drift*0.6);
      FlameHeight := 0.44+Flank+0.31*Broad+0.55*Body+0.31*Eddy+0.16*Grain;
      Heat := 0.13+2.15*(FlameHeight-Altitude)+0.15*Grain;
      Field[Y*Columns+X] := Sat(Heat)*BaseFade;
    end;
  end;
  BuildFireRamp(A,Ramp);
  A.Canvas.PaintScalarField(Field,Columns,Rows,Ramp,A.Alpha(1));
end;

procedure DrawAnger(const A: TMentalArt);
var
  I: Integer;
  Phase, X, Y, Radius, Opacity: Double;
  Hot: TRGB;
begin
  PaintFire(A);
  Hot := Tint(A.Accent,RGB($FFFDF0),0.67);
  for I := 0 to A.Count(220)-1 do
  begin
    Phase := Frac(A.Rnd(I,3)+A.Time*(0.39+0.75*A.Rnd(I,2)));
    X := A.X+A.W*(A.Rnd(I,6)-0.5)+A.UnitSize*27*Sin(Phase*4+I);
    Y := A.Y+A.H*(0.54-(0.40+0.39*A.Rnd(I,7))*Phase);
    Radius := A.UnitSize*(0.65+4.8*Sqr(A.Rnd(I,5)))*(1.1-0.6*Phase);
    Opacity := Sqr(Sin(Phase*Pi))*(0.43+0.54*A.Rnd(I,10));
    if I mod 4 = 0 then
      A.Canvas.Oval(X,Y,Radius*2.8,Radius*3.5,0,0.90,A.Ink,A.Alpha(Opacity*0.49));
    A.Canvas.Oval(X,Y,Radius,Radius*1.34,0,0.29,Hot,A.Alpha(Opacity));
  end;
end;

procedure DrawDownpour(const A: TMentalArt);
var
  I, N: Integer;
  X, Y, U, V, L, Lean, Weight, Opacity: Double;
  C: TRGB;
  P, Q: TPointF;
begin
  if A.Mood = mmSadness then N := A.Count(106)
  else N := A.Count(72);
  for I := 0 to N-1 do
  begin
    X := A.W*(1.10*A.Rnd(I,0)-0.05);
    U := A.Rnd(I,1);
    V := A.Rnd(I,2);
    if A.Mood = mmSadness then
    begin
      U := Frac(U+A.Time*(0.59+0.49*V));
      Y := (1.28*U-0.17)*A.H;
      L := A.UnitSize*(16+100*Sqr(V));
      Lean := 0.07;
      if A.Alternate then Lean := -0.29;
      P := PointF(X-Lean*Y,Y);
      Q := PointF(P.X-Lean*L,Y+L);
      C := A.Ink;
      if I mod 4 = 0 then C := A.Accent;
      A.Needle(P,Q,0.8+2.5*V,C,0.34+0.50*A.Rnd(I,4));
      if I mod 5 = 0 then
        A.Canvas.Oval(Q.X,Q.Y,1.5*A.UnitSize,4.0*A.UnitSize,0,0.18,C,A.Alpha(0.62));
    end
    else
    begin
      Y := -A.H*(0.13+0.42*U);
      L := A.H*(0.26+0.75*Sqr(V))+A.H*0.16*(1+Sin(A.Time*0.81+U*2.2));
      if A.Alternate then
      begin
        X := X+A.W*0.016*Sin(I*0.37+A.Time);
        L := L*(0.6+0.62*Abs(Cos(I*0.13)));
      end;
      Weight := 1.0+11*Sqr(A.Rnd(I,3));
      Opacity := 0.35+0.57*A.Rnd(I,5);
      A.Needle(PointF(X,Y+L),PointF(X,Y),Weight,A.Ink,Opacity);
      if I mod 3 = 0 then
        A.Needle(PointF(X+A.UnitSize*6,Y+L*0.84),PointF(X+A.UnitSize*2,Y),0.7,A.Accent,0.53);
    end;
  end;
end;

procedure DrawCoils(const A: TMentalArt);
var
  I, N: Integer;
  P, Q: TPointF;
  R, Phase, Theta, Warp, Opacity, Turns: Double;
  C: TRGB;
begin
  case A.Mood of
    mmConfusion:
      begin
        N := A.Count(5);
        for I := 0 to N-1 do
        begin
          Theta := I*TURN/N+A.Time*0.84;
          R := Min(A.W,A.H)*(0.57+0.18*Sin(A.Time*1.4+I));
          Turns := 0.84;
          if A.Alternate then Turns := -1.17;
          A.Swirl(A.X,A.Y,R,Theta,Turns,4.2,0.12,A.Ink,0.84);
          A.Swirl(A.X,A.Y,R*0.96,Theta+0.033,Turns,1.8,0.12,A.Accent,0.73);
        end;
        for I := 0 to A.Count(16)-1 do
        begin
          P := A.Around(A.Time*0.66+A.Rnd(I,4)*TURN,A.UnitSize*(165+A.Rnd(I,1)*260));
          A.Glint(P.X,P.Y,A.UnitSize*(4+A.Rnd(I,6)*13),A.Time+I,A.Accent,0.67);
        end;
      end;
    mmAnxiety, mmPerplexity:
      begin
        N := A.Count(13);
        if A.Mood = mmAnxiety then N := A.Count(15);
        for I := 0 to N-1 do
        begin
          Phase := A.Time*(0.91+0.30*A.Rnd(I,3))+A.Rnd(I,1)*TURN;
          P := A.EdgePoint(I,0.32);
          P.X := P.X+Sin(Phase)*A.UnitSize*33;
          P.Y := P.Y+Cos(Phase*0.72)*A.UnitSize*21;
          R := A.UnitSize*(24+64*A.Rnd(I,2));
          C := A.Ink;
          Warp := 0.25;
          Turns := 1.44;
          if A.Mood = mmAnxiety then
          begin
            A.Canvas.Oval(P.X,P.Y,R*1.94,R*0.67,0,0.80,A.Ink,A.Alpha(0.28));
            A.Canvas.Oval(P.X-R*0.49,P.Y+R*0.22,R*0.94,R*0.43,0,0.66,A.Ink,A.Alpha(0.22));
            R := R*1.11;
            Turns := 0.71;
            Warp := 0.57;
          end;
          if Odd(I) then Turns := -Turns;
          if A.Alternate then
          begin
            Warp := Warp+0.23;
            if A.Mood = mmAnxiety then R := R*1.16
            else R := R*1.43;
            C := Tint(A.Ink,A.Accent,0.20);
          end;
          Theta := A.Rnd(I,8)*TURN+0.38*Sin(Phase*1.21);
          A.Swirl(P.X,P.Y,R,Theta,Turns,2.3,Warp,C,0.78);
          A.Swirl(P.X+A.UnitSize*9,P.Y+A.UnitSize*6,R*0.87,Theta+0.32,Turns*0.85,
            1.5,Warp,A.Accent,0.61);
        end;
      end;
    mmMadness:
      begin
        N := A.Count(7);
        for I := 0 to N-1 do
        begin
          Theta := I*TURN/N-A.Time*0.85;
          R := Min(A.W,A.H)*(0.66+0.24*A.Rnd(I,3));
          Warp := 0.22+0.14*Sin(A.Time*2.3+I*1.5);
          Turns := -0.81;
          if A.Alternate then Turns := 1.02;
          A.Swirl(A.X+A.UnitSize*19*Sin(A.Time*4+I),A.Y,R,Theta,Turns,10,Warp,A.Ink,0.90);
          A.Swirl(A.X,A.Y,R*0.96,Theta+0.057,Turns,2.2,Warp,A.Accent,0.58);
        end;
        for I := 0 to A.Count(61)-1 do
        begin
          P := A.EdgePoint(I,0.22);
          Phase := A.Rnd(I,2)*TURN+A.Time*3.4;
          Theta := Phase+Sin(Phase*1.33);
          Q := Polar(P.X,P.Y,Theta,A.UnitSize*(10+A.Rnd(I,4)*72));
          Opacity := 0.48+0.49*Sin(Phase);
          A.Needle(P,Q,1.4+5*A.Rnd(I,7),A.Ink,Opacity);
        end;
      end;
  end;
end;

procedure DrawShadows(const A: TMentalArt);
const
  STEPS = 18;
var
  I, J, N: Integer;
  Points: array[0..STEPS*2] of TPointF;
  Theta, Phase, U, Base, R, W, Length, Inner, Drift, Opacity: Double;
  P: TPointF;
  C: TRGB;
begin
  N := A.Count(25);
  if A.Mood = mmIntimidation then N := A.Count(20);
  for I := 0 to N-1 do
  begin
    Theta := TURN*(I+0.65*A.Rnd(I,1))/N;
    Phase := A.Time*(0.48+0.36*A.Rnd(I,2))+A.Rnd(I,3)*TURN;
    Base := A.Reach*0.88;
    Inner := Min(A.W,A.H)*(0.27+0.15*A.Rnd(I,4));
    W := 0.05+0.25*Sqr(A.Rnd(I,5));
    Drift := 0.18+0.42*A.Rnd(I,6);
    Opacity := 0.74;
    C := A.Ink;
    case A.Mood of
      mmFear:
        begin
          Inner := Inner*(1+0.24*Sin(Phase*1.3));
          Drift := Drift*1.72;
          Opacity := 0.66+0.29*Sin(Phase);
          if I mod 5 = 0 then C := Tint(A.Ink,A.Accent,0.34);
        end;
      mmDespair:
        begin
          Inner := Inner*(1.32-0.68*A.Beat);
          if Sin(Theta) < -0.24 then Inner := Inner*1.56;
          W := W*1.90;
          Drift := Drift*0.57;
          Opacity := 0.82+0.16*Sin(Phase);
          if Odd(I) then C := Tint(A.Ink,A.Accent,0.25);
        end;
      mmIntimidation:
        begin
          Inner := Inner*(1.00+0.35*Abs(Cos(Theta)));
          W := W*0.79;
          Drift := Drift*1.2;
          if I mod 4 = 0 then C := A.Accent;
        end;
    end;
    if A.Alternate then
    begin
      Theta := Theta+0.31;
      W := W*1.27;
      Drift := Drift*1.56;
      Inner := Inner*1.07;
    end;
    Length := Base-Inner;
    W := Max(W,0.025);
    for J := 0 to STEPS do
    begin
      U := J/STEPS;
      R := Base-Length*U;
      if A.Mood = mmIntimidation then
        P := A.Around(Theta+(U-0.46)*Drift+0.17*Abs(Sin(U*9+Phase)),R)
      else
        P := A.Around(Theta+Drift*U*Sin(Phase+U*5),R);
      Points[J] := Polar(P.X,P.Y,Theta+Pi/2,W*R*(1-U));
      Points[High(Points)-J] := Polar(P.X,P.Y,Theta-Pi/2,W*R*(1-U));
    end;
    A.Canvas.Polygon(Points,C,A.Alpha(Opacity));
    if A.Mood = mmFear then
      A.Canvas.Oval(P.X,P.Y,A.UnitSize*52,A.UnitSize*38,0,0.76,A.Ink,A.Alpha(0.20));
  end;
end;

procedure DrawDisgust(const A: TMentalArt);
const
  STEPS = 32;
var
  I, J, N: Integer;
  Phase, R, Theta, W, Base, Wave, Temp, Opacity: Double;
  C: TRGB;
  Q, P: TPointF;
begin
  N := A.Count(12);
  for I := 0 to N-1 do
  begin
    Phase := Frac(I/N+A.Time*0.43);
    Base := A.UnitSize*98+A.Reach*0.91*Phase;
    W := 0.5+(1-Phase)*7.5;
    Opacity := Sin(Phase*Pi)*0.84;
    Temp := A.Time*0.75+I*0.41;
    C := A.Ink;
    if I mod 3 = 0 then C := A.Accent;
    Q := PointF(0,0);
    for J := 0 to STEPS do
    begin
      Theta := J*TURN/STEPS;
      Wave := Sin(Theta*3+Temp)+0.6*Cos(Theta*5-Temp*1.1);
      if A.Alternate then Wave := 0.6*Sin(Theta*2+Temp)+0.95*Cos(Theta*9-Temp);
      R := Base*(1+Wave*0.11);
      P := A.Around(Theta,R);
      if J > 0 then A.Line(Q,P,W*(0.78+0.24*Cos(Theta*4+Temp)),C,Opacity);
      Q := P;
    end;
  end;
end;

procedure DrawSlashes(const A: TMentalArt);
var
  I, N: Integer;
  Phase, X, Y, L, Angle, Weight, Depth: Double;
  P, Q: TPointF;
  C: TRGB;
begin
  N := A.Count(66);
  if A.Mood = mmPanic then N := A.Count(93);
  for I := 0 to N-1 do
  begin
    Phase := Frac(A.Rnd(I,4)+A.Time*(0.42+0.65*A.Rnd(I,1)));
    Y := A.H*A.Rnd(I,8);
    X := A.W*(1.77*Phase-0.45);
    Angle := -0.53;
    if A.Alternate then Angle := 0.68;
    C := A.Ink;
    Depth := 0.32+0.68*Sqr(2*Y/A.H-1);
    if A.Mood = mmPanic then
    begin
      X := X+A.W*0.29*Sin(Phase*TURN);
      Y := Y+A.UnitSize*13*Sin(Phase*31+I);
      L := A.W*(0.11+0.54*Sqr(A.Rnd(I,2)));
      Weight := 1.6+8.6*Sqr(A.Rnd(I,3));
      if I mod 4 = 0 then C := A.Accent;
    end
    else
    begin
      L := A.W*(0.064+0.27*Sqr(A.Rnd(I,2)));
      Weight := 0.65+2.4*Sqr(A.Rnd(I,3));
      Y := Y+A.UnitSize*3.7*Sin(A.Time*19+I*0.7);
      if I mod 7 = 0 then C := A.Accent;
    end;
    P := PointF(X,Y);
    Q := Polar(X,Y,Angle,L);
    A.Needle(P,Q,Weight,C,(0.38+0.58*Depth)*Sin(Phase*Pi));
  end;
end;

procedure Bolt(const A: TMentalArt; const Start, Finish: TPointF;
  ID: Integer; Weight, Jitter, Opacity: Double; Fork: Boolean);
const
  STEPS = 13;
var
  Nodes: array[0..STEPS] of TPointF;
  I: Integer;
  DX, DY, D, U, V, J, T, K: Double;
  Tip: TPointF;
begin
  DX := Finish.X-Start.X;
  DY := Finish.Y-Start.Y;
  D := Max(1,Sqrt(DX*DX+DY*DY));
  T := A.Time*23;
  for I := 0 to STEPS do
  begin
    U := I/STEPS;
    V := (A.Rnd(ID*STEPS+I,17)-0.5)*0.92;
    K := Noise(ID*3.71+I*1.91,T,A.Seed)-0.5;
    J := Jitter*Sin(Pi*U)*(V+K);
    Nodes[I] := PointF(Start.X+DX*U-DY/D*J,Start.Y+DY*U+DX/D*J);
  end;
  for I := 1 to STEPS do
    A.Line(Nodes[I-1],Nodes[I],Weight*3.8,A.Ink,Opacity*0.26);
  for I := 1 to STEPS do
    A.Line(Nodes[I-1],Nodes[I],Weight*(1.26-I/(STEPS*1.8)),A.Accent,Opacity);
  if Fork then
    for I in [4,8] do
    begin
      U := (I-6)*0.12;
      Tip := PointF(Nodes[I].X+DX*0.33-DY*U,Nodes[I].Y+DY*0.33+DX*U);
      Bolt(A,Nodes[I],Tip,ID*3+I,Weight*0.43,Jitter*0.68,Opacity*0.77,False);
    end;
end;

procedure DrawElectricity(const A: TMentalArt);
var
  I, N: Integer;
  Theta, Phase, Radius, Length, Opacity, Weight, Jitter: Double;
  P, Q: TPointF;
begin
  if A.Mood = mmShock then N := A.Count(14)
  else N := A.Count(9);
  for I := 0 to N-1 do
  begin
    Phase := Frac(A.Rnd(I,3)+A.Time*(1.92+A.Rnd(I,8)*1.5));
    Theta := TURN*(I+0.40*A.Rnd(I,1))/N;
    Radius := Min(A.W,A.H)*(0.26+0.14*A.Rnd(I,6));
    Length := A.UnitSize*(84+318*A.Rnd(I,4));
    Weight := 1.8+3.9*Sqr(A.Rnd(I,5));
    Jitter := A.UnitSize*(36+56*A.Rnd(I,7));
    Opacity := 0.34+0.60*Sqr(Sin(Phase*Pi));
    if A.Mood = mmTension then
    begin
      Weight := Weight*0.29;
      Length := Length*0.55;
      Opacity := Opacity*0.70;
      Jitter := Jitter*0.43;
    end;
    if A.Alternate then
    begin
      Theta := Theta-0.74*Sin(Theta)+0.23;
      Length := Length*1.40;
      Jitter := Jitter*1.29;
    end;
    P := A.Around(Theta,Radius+Phase*A.UnitSize*29);
    Q := A.Around(Theta+0.39*(A.Rnd(I,11)-0.5),Radius+Length);
    Bolt(A,P,Q,I,Weight,Jitter,Opacity,A.Mood = mmShock);
    if (A.Mood = mmShock) and (I mod 3 = 0) then
      A.Glint(P.X,P.Y,A.UnitSize*(9+26*Sqr(Sin(Phase*Pi))),Theta,A.Accent,Opacity);
  end;
end;

// Aの時刻と演出中心から電流の進行位置を求め、枝と発光をフレームへ合成する。
procedure DrawElectricCurrent(const A: TMentalArt);
const
  STEPS = 19;
  BranchNodes: array[0..7] of Integer = (6,12,4,15,9,2,17,10);
  GlowWidths: array[0..2] of Double = (28,8,2.8);
  GlowAlpha: array[0..2] of Double = (0.24,0.70,1.0);
var
  Nodes: array[0..STEPS] of TPointF;
  SegmentAlpha: array[1..STEPS] of Double;
  Colors: array[0..2] of TRGB;
  I, Layer, LastNode, BaseNode: Integer;
  Phase, Head, Life, U, Bend, StepFraction, BranchGrowth, Side: Double;
  ShortSide, Span, Direction: Double;
  P, Q: TPointF;
begin
  ShortSide := Min(A.W,A.H);
  Span := A.W+22*A.UnitSize;
  Direction := 1;
  if A.Alternate then Direction := -1;

  // 走行位置と枝分かれを各フレームの時刻から直接求める。
  Phase := Frac(A.Time*1.25+0.52);
  Head := 0.10+1.73*Phase;
  Life := Smooth(0.0,0.075,Phase)*(1-Smooth(0.72,1.0,Phase));
  if Life <= 0 then Exit;

  for I := 0 to STEPS do
  begin
    U := I/STEPS;
    Bend := 0.58*(2*A.Rnd(I,21)-1)+0.42*(2*Noise(I*1.73,A.Time*18,A.Seed)-1);
    Nodes[I] := PointF(A.X+Direction*Span*(U-0.5),
      A.Y+ShortSide*(0.115*Bend+0.027*Sin(U*TURN*1.65+Phase*TURN)));
  end;

  for I := 0 to Min(A.Count(3),Length(BranchNodes))-1 do
  begin
    BaseNode := BranchNodes[I];
    U := BaseNode/STEPS;
    BranchGrowth := Smooth(U,U+0.16,Head);
    if BranchGrowth <= 0 then Continue;
    Side := 1;
    if Odd(I) then Side := -1;
    P := Nodes[BaseNode];
    Q := PointF(P.X+Direction*Span*(0.09+0.09*A.Rnd(I,25))*BranchGrowth,
      P.Y+Side*ShortSide*(0.065+0.055*A.Rnd(I,23))*BranchGrowth);
    Bolt(A,P,Q,40+I,0.95,ShortSide*0.044*BranchGrowth,
      Life*BranchGrowth*(0.72-0.37*Smooth(0.22,0.78,Head-U)),False);
  end;

  // 先端の線分を進行位置で切り、外側の光から白い芯まで順に合成する。
  LastNode := Ceil(STEPS*Min(1.0,Head));
  StepFraction := Sat(Head*STEPS-LastNode+1);
  P := Nodes[LastNode-1];
  Q := Nodes[LastNode];
  Nodes[LastNode] := PointF(Mix(P.X,Q.X,StepFraction),Mix(P.Y,Q.Y,StepFraction));
  for I := 1 to LastNode do
    SegmentAlpha[I] := Life*(0.48+0.52*(1-Smooth(0.05,0.48,Head-I/STEPS)));

  Colors[0] := A.Ink;
  Colors[1] := Tint(A.Ink,A.Accent,0.22);
  Colors[2] := A.Accent;
  for Layer := 0 to High(GlowWidths) do
    for I := 1 to LastNode do
    begin
      P := Nodes[I-1];
      Q := Nodes[I];
      A.Canvas.GlowStroke(P.X,P.Y,Q.X,Q.Y,A.Width(GlowWidths[Layer]),Colors[Layer],
        A.Alpha(GlowAlpha[Layer]*SegmentAlpha[I]));
    end;
end;

procedure DrawDramatic(const A: TMentalArt);
begin
  case A.Mood of
    mmAnger: DrawAnger(A);
    mmSadness, mmDejection: DrawDownpour(A);
    mmAnxiety, mmConfusion, mmPerplexity, mmMadness: DrawCoils(A);
    mmFear, mmDespair, mmIntimidation: DrawShadows(A);
    mmDisgust: DrawDisgust(A);
    mmShock: DrawElectricity(A);
    mmTension:
      begin
        DrawSlashes(A);
        DrawElectricity(A);
      end;
    mmPanic: DrawSlashes(A);
    mmElectricCurrent: DrawElectricCurrent(A);
  end;
end;

end.
