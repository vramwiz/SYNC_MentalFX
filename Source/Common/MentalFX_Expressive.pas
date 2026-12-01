unit MentalFX_Expressive;

// Copyright (c) 2026 VRAMの魔術師
// SPDX-License-Identifier: GPL-3.0-only
// 光、花、波紋、集中線、氷など、明るさや速度で心理を表すモチーフ。

interface

uses MentalFX_Art;

// 担当する心理状態のモチーフをフレームへ合成する。
procedure DrawExpressive(const A: TMentalArt);

implementation

uses System.Math, System.Types, MentalFX_Settings, MentalFX_Math, MentalFX_Raster;

procedure DrawSpokes(const A: TMentalArt; Mode: Integer);
var
  I, N: Integer;
  Phase, Theta, Inner, Outer, Weight, Opacity, R, Tilt: Double;
  C: TRGB;
  P, Q: TPointF;
begin
  case Mode of
    0: N := A.Count(30);
    1: N := A.Count(58);
  else
    N := A.Count(45);
  end;
  for I := 0 to N-1 do
  begin
    Phase := Frac(A.Rnd(I,0)+A.Time*(0.17+A.Rnd(I,1)*0.30));
    Theta := TURN*(I+A.Rnd(I,2)*0.87)/N;
    R := Max(0.16, Abs(Sin(Theta)));
    Inner := Min(A.W,A.H)*(0.25+0.10*(1-R))*(0.87+0.33*A.Rnd(I,6));
    Outer := A.Reach;
    Opacity := 0.72;
    Tilt := 0;
    Weight := 1+A.Rnd(I,7)*3;
    C := A.Ink;
    case Mode of
      0:
        begin
          Inner := Inner+A.UnitSize*Phase*126;
          Outer := Inner+A.UnitSize*(85+175*A.Rnd(I,8)+Phase*98);
          Weight := 3+A.Rnd(I,7)*14;
          Opacity := Sin(Pi*Phase)*0.49;
          if I mod 3 <> 0 then C := A.Accent;
          Tilt := 0.045*Sin(Theta*3+A.Time);
        end;
      1:
        begin
          Inner := Inner*(1.0+0.62*Phase);
          Weight := Weight*4.6;
          Opacity := 0.32+0.63*Sin(Pi*Phase);
          if I mod 3 = 0 then C := A.Accent;
          Tilt := 0.09*Sin(Theta-A.Time*2.6);
        end;
      3:
        begin
          Inner := Inner*(0.95+0.60*Phase);
          Opacity := 0.39+0.56*Sin(Pi*Phase);
          if I mod 4 = 0 then C := A.Accent;
        end;
    end;
    if A.Alternate then
    begin
      Theta := Theta+0.10+0.15*Sin(Theta*2);
      Inner := Inner*(1.08+0.35*Cos(Theta*2));
      Weight := Weight*0.73;
      Tilt := Tilt-0.07;
      if Mode in [1,3] then Outer := Inner+(Outer-Inner)*(0.48+0.52*A.Rnd(I,10));
    end;
    P := A.Around(Theta,Inner);
    Q := A.Around(Theta+Tilt,Outer);
    A.Needle(P,Q,Weight, C,Opacity);
  end;
end;

procedure DrawSurprise(const A: TMentalArt);
var
  I, N: Integer;
  ShortSide, Theta, Phase, Inner, Tail, Length, Weight, Opacity, Travel: Double;
  C: TRGB;
begin
  N := A.Count(118);
  ShortSide := Min(A.W,A.H);
  for I := 0 to N-1 do
  begin
    Theta := TURN*(I+A.Rnd(I,2)*0.91)/N;
    Inner := ShortSide*(0.19+0.13*A.Rnd(I,3));
    Travel := ShortSide*(0.57+0.30*A.Rnd(I,4));
    Length := ShortSide*(0.31+0.39*A.Rnd(I,5));
    Weight := 1.4+7.5*Sqr(A.Rnd(I,6));
    Opacity := 0.78+0.22*A.Rnd(I,7);
    Phase := Frac(A.Rnd(I,0)+A.Time*(2.5+2.6*A.Rnd(I,1)));
    C := A.Ink;
    if I mod 9 = 0 then C := A.Accent;
    if A.Alternate then
    begin
      Theta := Theta+0.18*Sin(Theta*2);
      Inner := Inner*(0.99+0.26*Cos(Theta*2));
      Length := Length*0.78;
      Weight := Weight*0.81;
      if I mod 5 = 1 then C := A.Accent;
    end;
    // 進行方向に沿って線の両端を移動し、短い尾を引きながら外へ抜ける。
    Inner := Inner+Travel*Phase;
    Tail := Inner+Length;
    Opacity := Opacity*Smooth(0,0.12,Phase)*(1-Smooth(0.77,1,Phase));
    A.Needle(A.Around(Theta,Inner),A.Around(Theta,Tail),Weight,C,Opacity);
  end;
end;

procedure DrawJoy(const A: TMentalArt);
var
  I: Integer;
  P: TPointF;
  Lift, Radius, Angle: Double;
  C: TRGB;
begin
  DrawSpokes(A,0);
  for I := 0 to A.Count(28)-1 do
  begin
    P := A.EdgePoint(I,0.28);
    Lift := Sin(A.Time*(1.8+A.Rnd(I,1))+A.Rnd(I,2)*TURN);
    Radius := A.UnitSize*(6+26*Sqr(A.Rnd(I,3)))*(1+Lift*0.24);
    Angle := A.Rnd(I,7)*TURN+A.Time*0.42;
    P.Y := P.Y+A.UnitSize*Lift*27;
    C := A.Ink;
    if I mod 3 <> 0 then C := A.Accent;
    if A.Alternate or (I mod 3 = 1) then A.Glint(P.X,P.Y,Radius*1.14,Angle,C,0.91)
    else
    begin
      A.Star(P.X,P.Y,Radius*1.14,Angle,A.Paper,0.92);
      A.Star(P.X,P.Y,Radius,Angle,C,0.96);
    end;
    A.Canvas.Oval(P.X+Radius*0.91,P.Y-Radius*0.88,Radius*0.13,Radius*0.13,
      0,0.08,A.Accent,A.Alpha(0.84));
  end;
end;

procedure DrawDecorations(const A: TMentalArt);
var
  I: Integer;
  P, Q: TPointF;
  T, B, R, Angle, Drift, Pulse: Double;
  C: TRGB;
begin
  for I := 0 to A.Count(36)-1 do
  begin
    P := A.EdgePoint(I,0.27);
    Drift := A.Time*(0.3+0.40*A.Rnd(I,7))+A.Rnd(I,0)*TURN;
    Pulse := Sin(Drift*1.55+A.Rnd(I,11)*4);
    R := A.UnitSize*(6+44*Sqr(A.Rnd(I,1)))*(0.90+0.15*Pulse);
    P.X := P.X+A.UnitSize*Sin(Drift)*24;
    P.Y := P.Y+A.UnitSize*Cos(Drift*0.83)*38;
    Angle := A.Rnd(I,8)*TURN+Drift*0.48;
    C := Tint(A.Ink,A.Accent,A.Rnd(I,9)*0.48);
    case A.Mood of
      mmHappiness:
        if (I mod 4 = 1) or (A.Alternate and Odd(I)) then
        begin
          A.Canvas.Oval(P.X,P.Y,R,R,0,0.1,A.Accent,A.Alpha(0.15));
          A.Ring(P.X,P.Y,R,R,1.6,A.Paper,0.86);
          Q := Polar(P.X,P.Y,3.95,R*0.65);
          A.Canvas.Oval(Q.X,Q.Y,R*0.20,R*0.10,0,0.16,A.Paper,A.Alpha(0.95));
          A.Glint(P.X+R,P.Y-R*0.34,R*0.18,0,C,0.72);
        end
        else A.Rosette(P.X,P.Y,R,Angle,C,0.83);
      mmFlutter:
        if I mod 4 = 0 then A.Glint(P.X,P.Y,R*0.77,Pi/2,A.Paper,0.98)
        else if A.Alternate and (I mod 3 = 1) then A.Rosette(P.X,P.Y,R,Angle,C,0.91)
        else
        begin
          R := R*(1+0.13*Sin(A.Time*4+A.Rnd(I,3)*2));
          A.Heart(P.X,P.Y,R*1.14,0.48*Sin(Angle),A.Paper,0.93);
          A.Heart(P.X,P.Y,R,0.48*Sin(Angle),C,0.96);
          A.Canvas.Oval(P.X-R*0.34,P.Y-R*0.47,R*0.16,R*0.08,0,0.14,
            A.Accent,A.Alpha(0.79));
        end;
      mmLonging:
        begin
          if I mod 7 = 0 then
          begin
            T := -1.50+0.39*Sin(Drift);
            Q := Polar(P.X,P.Y,T,A.UnitSize*(96+150*A.Rnd(I,6)));
            B := 0.13+0.15*Pulse;
            A.Needle(Q,P,11,C,B);
          end;
          if Odd(I) then C := A.Accent;
          if A.Alternate and (I mod 3 = 0) then
            A.Ring(P.X,P.Y,R,R,0.9,A.Paper,0.38+0.30*Pulse);
          A.Glint(P.X,P.Y,(R*0.72+2)*(0.85+0.32*Pulse),Pi/2,C,0.73+0.22*Pulse);
          A.Glint(P.X,P.Y,R*0.29,Pi/2,A.Paper,0.94);
        end;
    end;
  end;
end;

procedure DrawRelief(const A: TMentalArt);
var
  I, N: Integer;
  Phase, R, CX, CY, Spread, YScale: Double;
begin
  N := A.Count(11);
  CX := A.X;
  CY := A.Y+A.H*0.29;
  YScale := 0.24;
  if A.Alternate then
  begin
    CY := A.Y;
    YScale := 0.55;
  end;
  Spread := Max(A.W,A.H)*0.60;
  for I := 0 to N-1 do
  begin
    Phase := Frac(I/N+A.Time*0.22);
    R := A.UnitSize*39+Spread*Phase;
    A.Ring(CX,CY,R,R*YScale,3.2,A.Ink,0.64*Sqr(Sin(Phase*Pi)));
    A.Ring(CX,CY-A.UnitSize*3,R*1.018,R*YScale,1.4,A.Accent,0.76*Sin(Phase*Pi));
  end;
  for I := 0 to A.Count(15)-1 do
  begin
    CX := A.W*A.Rnd(I,3);
    Phase := Frac(A.Rnd(I,9)+A.Time*0.11);
    CY := A.H*(0.76+0.23*A.Rnd(I,11)-0.51*Phase);
    R := A.UnitSize*(1.6+4*A.Rnd(I,2));
    A.Canvas.Oval(CX,CY,R,R*0.67,0,0.18,A.Accent,A.Alpha(0.78*Sin(Pi*Phase)));
  end;
end;

procedure DrawExcitement(const A: TMentalArt);
var
  I: Integer;
  Angle, R, Phase, Thickness: Double;
  P, Q: TPointF;
begin
  DrawSpokes(A,1);
  for I := 0 to A.Count(38)-1 do
  begin
    Angle := TURN*A.Rnd(I,5);
    Phase := Frac(A.Rnd(I,0)+A.Time*(0.70+0.65*A.Rnd(I,1)));
    R := Min(A.W,A.H)*(0.21+0.77*Phase);
    P := A.Around(Angle,R);
    Q := A.Around(Angle-0.025,R+A.UnitSize*(19+80*A.Rnd(I,2)));
    Thickness := 1.0+4*A.Rnd(I,3);
    A.Needle(P,Q,Thickness,A.Accent,0.96*Sin(Pi*Phase));
  end;
end;

procedure DrawResolve(const A: TMentalArt);
var
  I, J, N: Integer;
  Phase, DX, Height, X, Y, T, Wave: Double;
  P, Q: TPointF;
begin
  DrawSpokes(A,3);
  N := A.Count(22);
  for I := 0 to N-1 do
  begin
    Phase := Frac(A.Rnd(I,1)+A.Time*(0.36+A.Rnd(I,2)*0.23));
    DX := Mix(0.20,0.46,A.Rnd(I,3))*A.W;
    if Odd(I) then DX := -DX;
    Height := A.H*Mix(0.13,0.62,A.Rnd(I,4));
    X := A.X+DX;
    Y := A.Y+A.H*(0.65-1.15*Phase);
    Q := PointF(X,Y);
    for J := 1 to 8 do
    begin
      T := J/8;
      Wave := Sin(T*Pi+A.Rnd(I,7)*0.9);
      if A.Alternate then Wave := Wave+0.23*Sin(T*13);
      P := PointF(X+DX*(0.24*T+Wave*0.10),Y-Height*T);
      A.Line(Q,P,(0.9+2.8*Sin(T*Pi))*(1.1-Phase),A.Accent,0.85*Sin(Pi*Phase));
      Q := P;
    end;
  end;
end;

procedure DrawApathy(const A: TMentalArt);
var
  I: Integer;
  X, Y, R, U: Double;
  C: TRGB;
begin
  for I := 0 to A.Count(27)-1 do
  begin
    U := Frac(A.Rnd(I,1)+A.Time*(0.027+A.Rnd(I,2)*0.020));
    X := A.W*(1.7*U-0.35);
    Y := A.H*(0.10+0.89*A.Rnd(I,4))+A.UnitSize*12*Sin(A.Time*0.24+I);
    R := A.UnitSize*(42+150*A.Rnd(I,5));
    C := A.Accent;
    if Odd(I) then C := A.Ink;
    if A.Alternate then
      A.Canvas.Oval(X,Y,R*1.36,R*0.08,0,0.68,C,A.Alpha(0.24))
    else
    begin
      A.Needle(PointF(X-R,Y),PointF(X+R,Y),1.1,C,0.54);
      A.Needle(PointF(X+R*0.42,Y+A.UnitSize*5),PointF(X-R*0.41,Y+A.UnitSize*5),0.6,C,0.28);
    end;
  end;
end;

procedure DrawFrost(const A: TMentalArt);
var
  I, J, Side: Integer;
  P, Q, Branch: TPointF;
  ShortSide, X, Y, Theta, Radius, Growth, Width, Angle, Tone: Double;
begin
  ShortSide := Min(A.W,A.H);
  for I := 0 to A.Count(22)-1 do
  begin
    Side := I mod 4;
    case Side of
      0, 1:
        begin
          X := (Side*1.024-0.012)*A.W;
          Y := A.H*A.Rnd(I,17);
        end;
    else
      X := A.W*A.Rnd(I,17);
      Y := ((Side-2)*1.024-0.012)*A.H;
    end;
    Growth := Smooth(0.025+A.Rnd(I,23)*0.13,0.45+A.Rnd(I,24)*0.23,A.Time);
    if Growth <= 0 then Continue;
    Theta := ArcTan2(A.Y-Y,A.X-X)+0.76*(A.Rnd(I,18)-0.5);
    Radius := ShortSide*(0.10+0.27*Sqr(A.Rnd(I,19)))*Growth;
    Width := 1.2+3.9*Sqr(A.Rnd(I,20));
    Tone := 0.28+0.40*A.Rnd(I,21);
    if A.Alternate then
    begin
      Radius := Radius*1.18;
      Theta := Theta+0.24*Cos(Theta);
    end;
    P := PointF(X,Y);
    Q := Polar(X,Y,Theta,Radius);
    A.Needle(Q,P,Width,A.Paper,Tone*Growth);
    for J := 1 to 5 do
    begin
      Branch := Polar(X,Y,Theta,Radius*J/6);
      Angle := 0.53+Abs(Sin(J*1.7+I))*0.53;
      Q := Polar(Branch.X,Branch.Y,Theta-Angle,Radius*(0.31-0.038*J));
      A.Needle(Q,Branch,Width*0.68,A.Accent,Tone*0.77*Growth);
      Q := Polar(Branch.X,Branch.Y,Theta+Angle,Radius*(0.26-0.034*J));
      A.Needle(Q,Branch,Width*0.62,A.Paper,Tone*0.85*Growth);
    end;
    if I mod 4 = 0 then
      A.Glint(Q.X,Q.Y,A.UnitSize*(4+8*Sqr(Sin(A.Time*1.9+I))),Theta,A.Paper,Tone*Growth);
  end;
end;

procedure DrawIce(const A: TMentalArt);
var
  I: Integer;
  P, Tip, Base, L, R, Mid: TPointF;
  Theta, Size, W, Phase, Kick: Double;
begin
  DrawFrost(A);
  Kick := 0.34*(1-Smooth(0,0.38,A.Time));
  for I := 0 to A.Count(32)-1 do
  begin
    Phase := A.Rnd(I,1)*TURN+A.Time*0.57;
    Theta := A.Rnd(I,3)*TURN;
    P := A.EdgePoint(I,0.30);
    P.X := Mix(P.X,A.X,Kick);
    P.Y := Mix(P.Y,A.Y,Kick)+Sin(Phase)*A.UnitSize*3;
    Size := A.UnitSize*(12+104*Sqr(A.Rnd(I,0)));
    W := Size*(0.12+0.19*A.Rnd(I,4));
    if A.Alternate then
    begin
      Theta := ArcTan2(P.Y-A.Y,P.X-A.X)+Pi;
      Size := Size*1.37;
    end;
    Tip := Polar(P.X,P.Y,Theta,Size);
    Base := Polar(P.X,P.Y,Theta, -Size*0.52);
    L := Polar(P.X,P.Y,Theta-Pi/2,W);
    R := Polar(P.X,P.Y,Theta+Pi/2,W);
    Mid := Polar(P.X,P.Y,Theta-Pi/2,W*0.21);
    A.Canvas.Polygon([Tip,L,Base,Mid],A.Ink,A.Alpha(0.85));
    A.Canvas.Polygon([Tip,Mid,Base,R],A.Accent,A.Alpha(0.72));
    A.Line(Tip,Mid,0.72,A.Paper,0.87);
    A.Line(Mid,R,0.53,A.Paper,0.57);
    if I mod 5 = 0 then A.Glint(Tip.X,Tip.Y,W*1.3,Pi/2,A.Paper,0.50+0.38*Sin(Phase));
  end;
end;

procedure DrawExpressive(const A: TMentalArt);
begin
  case A.Mood of
    mmJoy: DrawJoy(A);
    mmHappiness, mmFlutter, mmLonging: DrawDecorations(A);
    mmRelief: DrawRelief(A);
    mmExcitement: DrawExcitement(A);
    mmSurprise: DrawSurprise(A);
    mmResolve: DrawResolve(A);
    mmApathy: DrawApathy(A);
    mmStunned: DrawIce(A);
  end;
end;

end.
