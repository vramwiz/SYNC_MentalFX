program MentalFX_RenderTests;

// Copyright (c) 2026 VRAMの魔術師
// SPDX-License-Identifier: GPL-3.0-only
// 本番AUF2の登録・タイムライン・透過出力を検査し、描画画像を保存する。

{$APPTYPE CONSOLE}
{$R+}{$Q+}

uses System.SysUtils, System.Math, System.Diagnostics, Winapi.Windows, Vcl.Imaging.pngimage,
  AviUtl2FilterTypes in '..\Source\Lib\AviUtl2FilterTypes.pas',
  MentalFX_Settings in '..\Source\Common\MentalFX_Settings.pas';

type
  TGetTable = function: PFILTER_PLUGIN_TABLE; cdecl;
  TInitialize = function(Version: Cardinal): Byte; cdecl;
  TRequired = function: Cardinal; cdecl;
  TUninitialize = procedure; cdecl;
  TPixels = array of TPIXEL_RGBA;
  TMoodOptions = array[0..Ord(High(TMentalMood))+1] of TFILTER_ITEM_SELECT_ITEM;
  PMoodOptions = ^TMoodOptions;

var
  Table: PFILTER_PLUGIN_TABLE;
  Scene: TSCENE_INFO;
  Obj: TOBJECT_INFO;
  Video: TFILTER_PROC_VIDEO;
  Pixels: TPixels;
  Calls: Integer;
  MoodItem: PFILTER_ITEM_SELECT;
  Pattern, CenterX, CenterY, Strength, Density, Speed: PFILTER_ITEM_TRACK;
  Background: PFILTER_ITEM_CHECK;
  Base, Ink, Accent: PFILTER_ITEM_COLOR;
  OutDir: string;

procedure Check(Condition: Boolean; const Detail: string);
begin
  if not Condition then raise Exception.Create(Detail);
end;

procedure RejectInput(Buffer: PPIXEL_RGBA); cdecl;
begin
  raise Exception.Create('A generator accessed the input image');
end;

procedure ReceiveImage(Buffer: PPIXEL_RGBA; Width, Height: Integer); cdecl;
begin
  Check((Width=Scene.Width) and (Height=Scene.Height),'Incorrect object dimensions');
  Inc(Calls);
  SetLength(Pixels,Width*Height);
  Move(Buffer^,Pixels[0],Length(Pixels)*SizeOf(TPIXEL_RGBA));
end;

function Draw(Frame: Integer; Total: Integer = 90): TPixels;
var
  Before: Integer;
begin
  Obj.Frame := Frame;
  Obj.FrameTotal := Total;
  Obj.Time := Frame*Scene.Scale/Scene.Rate;
  Obj.TimeTotal := Total*Scene.Scale/Scene.Rate;
  Before := Calls;
  Check(Table^.Func_Proc_Video(@Video)=1,'Video callback failed');
  Check(Calls=Before+1,'Missing or repeated output');
  Result := Copy(Pixels);
end;

function Equal(const A, B: TPixels): Boolean;
begin
  Result := (Length(A)=Length(B)) and CompareMem(@A[0],@B[0],Length(A)*SizeOf(TPIXEL_RGBA));
end;

function Coverage(const Image: TPixels): Integer;
var
  Pixel: TPIXEL_RGBA;
begin
  Result := 0;
  for Pixel in Image do
    if Pixel.A > 0 then Inc(Result)
    else Check((Pixel.R or Pixel.G or Pixel.B)=0,'Transparent pixel contains colour');
end;

function MaxAlpha(const Image: TPixels): Byte;
var
  Pixel: TPIXEL_RGBA;
begin
  Result := 0;
  for Pixel in Image do Result := Max(Result,Pixel.A);
end;

function CenterOfAlpha(const Image: TPixels): Double;
var
  I: Integer;
  Weight, Position: Int64;
begin
  Weight := 0;
  Position := 0;
  for I := 0 to High(Image) do
  begin
    Inc(Weight,Image[I].A);
    Inc(Position,Int64(I mod Scene.Width)*Image[I].A);
  end;
  Result := Position/Max(1,Weight);
end;

procedure SaveImage(const Image: TPixels; const Name: string);
var
  PNG: TPngImage;
  X,Y,I: Integer;
  Row: PByte;
begin
  if OutDir = '' then Exit;
  PNG := TPngImage.CreateBlank(COLOR_RGBALPHA,8,Scene.Width,Scene.Height);
  try
    for Y := 0 to Scene.Height-1 do
    begin
      Row := PNG.Scanline[Y];
      for X := 0 to Scene.Width-1 do
      begin
        I := Y*Scene.Width+X;
        Row[X*3] := Image[I].B;
        Row[X*3+1] := Image[I].G;
        Row[X*3+2] := Image[I].R;
        PNG.AlphaScanline[Y]^[X] := Image[I].A;
      end;
    end;
    PNG.SaveToFile(IncludeTrailingPathDelimiter(OutDir)+Name+'.png');
  finally
    PNG.Free;
  end;
end;

procedure BindItems;
const
  Names: array[0..10] of string = ('心理状態','演出パターン','背景表示','背景基準色',
    '色1','色2','演出中心X','演出中心Y','強さ','密度','速度');
  Kinds: array[0..10] of string = ('select','track','check','color','color','color',
    'track','track','track','track','track');
var
  Items: array[0..10] of Pointer;
  P: PPointer;
  I: Integer;
  Item: PFILTER_ITEM_TRACK;
  M: TMentalMood;
begin
  P := PPointer(Table^.Items);
  for I := 0 to High(Items) do
  begin
    Check(P^<>nil,'Missing item '+Names[I]);
    Items[I] := P^;
    Item := Items[I];
    Check((string(Item^.Name)=Names[I]) and
      (string(Item^.ItemType)=Kinds[I]),'Wrong item '+Names[I]);
    Inc(P);
  end;
  Check(P^=nil,'Extra parameter');
  MoodItem := Items[0];
  Pattern := Items[1];
  Background := Items[2];
  Base := Items[3];
  Ink := Items[4];
  Accent := Items[5];
  CenterX := Items[6];
  CenterY := Items[7];
  Strength := Items[8];
  Density := Items[9];
  Speed := Items[10];
  for M := Low(TMentalMood) to High(TMentalMood) do
    with PMoodOptions(MoodItem^.List)^[Ord(M)] do
      Check((string(Name)=string(MENTAL_NAMES[M])) and (Value=Ord(M)),'Wrong mood order');
  Check(PMoodOptions(MoodItem^.List)^[Ord(High(TMentalMood))+1].Name=nil,'Unterminated selector');
  Check((MoodItem^.Value=Ord(mmJoy)) and (Background^.Value=1) and (Pattern^.Value=1),
    'Unexpected defaults');
  Check((CenterX^.Value=0) and (CenterY^.Value=0) and
    (Strength^.Value=100) and (Density^.Value=100) and (Speed^.Value=100),'Unexpected controls');
end;

procedure TestEffects;
var
  M: TMentalMood;
  Pass, Frame, I: Integer;
  Full, First, Second, Previous: TPixels;
  FirstPatterns: array[TMentalMood] of TPixels;
  Key: string;
begin
  for M := Low(TMentalMood) to High(TMentalMood) do
  begin
    MoodItem^.Value := Ord(M);
    for Pass := 1 to MENTAL_PATTERN_COUNT do
    begin
      Pattern^.Value := Pass;
      Frame := 24;
      if M in [mmSurprise,mmShock] then Frame := 2;
      Key := Format('%.2d_%d',[Ord(M)+1,Pass]);
      Background^.Value := 1;
      Check(Coverage(Draw(89))=0,'End did not fade '+Key);
      if M in [mmSurprise,mmShock] then
      begin
        First := Draw(0);
        Second := Draw(70);
        Check((MaxAlpha(First)=255) and (MaxAlpha(Second)=255), 'Impact did not hold opacity '+Key);
        Check(CompareMem(@First[Scene.Width*(Scene.Height div 2)+Scene.Width div 2],
          @Second[Scene.Width*(Scene.Height div 2)+Scene.Width div 2],SizeOf(TPIXEL_RGBA)),
          'Impact background brightness changed '+Key);
        I := MaxAlpha(Draw(85));
        Check((I>0) and (I<255),'Impact did not fade at the end '+Key);
      end
      else
        Check(Coverage(Draw(0))=0,'Start did not fade '+Key);
      Full := Draw(Frame);
      Check(Coverage(Full)=Length(Full),'Background did not fill the frame '+Key);
      SaveImage(Full,Key);
      Check(MaxAlpha(Draw(4,9))>0,'Short object was invisible '+Key);
      Check(MaxAlpha(Draw(0,1))>0,'Single frame object was invisible '+Key);

      Background^.Value := 0;
      First := Draw(Frame);
      I := Coverage(First);
      Check((I>0) and (I<Length(First)),'Transparent form failed '+Key);
      Second := Draw(Frame+5);
      Check(not Equal(First,Second),'Effect is static '+Key);
      Previous := Draw(Frame);
      Check(Equal(First,Previous),'Seek result changed '+Key);
      if Pass = 1 then
      begin
        SaveImage(First,Key+'_alpha');
        for I := Ord(Low(TMentalMood)) to Ord(M)-1 do
          Check(not Equal(First,FirstPatterns[TMentalMood(I)]),'Duplicate moods '+Key);
        FirstPatterns[M] := First;
      end
      else Check(not Equal(First,FirstPatterns[M]),'Identical patterns '+Key);
    end;
  end;
end;

procedure TestControls;
var
  A, B: TPixels;
begin
  Scene.Width := 540;
  Scene.Height := 540;
  MoodItem^.Value := Ord(mmRelief);
  Pattern^.Value := 2;
  Background^.Value := 0;
  Speed^.Value := 0;
  A := Draw(25);
  Check(Equal(A,Draw(36)),'Zero speed still moves');
  CenterX^.Value := 48;
  B := Draw(25);
  Check(CenterOfAlpha(B)>CenterOfAlpha(A)+10,'Center X did not move the rings');
  CenterY^.Value := -48;
  Check(not Equal(B,Draw(25)),'Center Y did not move the rings');
  CenterX^.Value := 0;
  CenterY^.Value := 0;
  Density^.Value := 0;
  Check(Coverage(Draw(25))=0,'Zero density produces marks');
  Density^.Value := 100;
  Strength^.Value := 0;
  Check(Coverage(Draw(25))=0,'Zero strength produces marks');
  Strength^.Value := 100;
  Speed^.Value := 100;
  Check(not Equal(A,Draw(25)),'Speed did not change motion');

  Background^.Value := 1;
  A := Draw(25);
  Base^.R := 212;
  Base^.G := 35;
  Base^.B := 68;
  B := Draw(25);
  Check(not Equal(A,B),'Background control ignored');
  Background^.Value := 0;
  A := Draw(25);
  Ink^.R := 255;
  Ink^.G := 33;
  Accent^.B := 255;
  Check(not Equal(A,Draw(25)),'Foreground colors ignored');
  Base^.R := $80;
  Base^.G := $80;
  Base^.B := $80;
  Ink^.R := $80;
  Ink^.G := $80;
  Accent^.B := $80;
  Scene.Width := 360;
  Scene.Height := 640;
  Check(Coverage(Draw(12))>0,'Portrait frame failed');
  Scene.Width := 8193;
  Check(Table^.Func_Proc_Video(@Video)=0,'Oversized output was accepted');
end;

procedure TestAnxietyDensity;
var
  Pass, Sparse, Standard, Dense: Integer;
begin
  Scene.Width := 640;
  Scene.Height := 360;
  MoodItem^.Value := Ord(mmAnxiety);
  Background^.Value := 0;
  for Pass := 1 to MENTAL_PATTERN_COUNT do
  begin
    Pattern^.Value := Pass;
    Density^.Value := 50;
    Sparse := Coverage(Draw(24));
    Density^.Value := 100;
    Standard := Coverage(Draw(24));
    Density^.Value := 150;
    Dense := Coverage(Draw(24));
    Check((Sparse > 0) and (Sparse < Standard) and (Standard < Dense),
      'Anxiety mark coverage did not increase with density');
  end;
  Density^.Value := 100;
end;

procedure TestElectricCurrentMotion;
var
  Pass, Direction: Integer;
  Early, Late: TPixels;
begin
  Scene.Width := 640;
  Scene.Height := 360;
  MoodItem^.Value := Ord(mmElectricCurrent);
  Background^.Value := 0;
  for Pass := 1 to MENTAL_PATTERN_COUNT do
  begin
    Pattern^.Value := Pass;
    Direction := 3-2*Pass;
    Early := Draw(14);
    Late := Draw(20);
    Check((Coverage(Early)>0) and (Coverage(Late)>Coverage(Early)),
      'Electric current did not extend across the frame');
    Check(Direction*(CenterOfAlpha(Late)-CenterOfAlpha(Early))>Scene.Width*0.17,
      'Electric current swept in the wrong direction');
    Speed^.Value := 0;
    Check(Equal(Draw(14),Draw(20)),'Zero speed still moves the electric current');
    Speed^.Value := 100;
  end;
end;

procedure Benchmark;
const
  Moods: array[0..4] of TMentalMood = (mmJoy,mmRelief,mmDespair,mmShock,mmElectricCurrent);
var
  M: TMentalMood;
  I: Integer;
  Timer: TStopwatch;
begin
  Scene.Width := 1920;
  Scene.Height := 1080;
  Background^.Value := 1;
  Pattern^.Value := 1;
  for M in Moods do
  begin
    MoodItem^.Value := Ord(M);
    Draw(6);
    Timer := TStopwatch.StartNew;
    for I := 6 to 10 do Draw(I);
    Writeln(Format('1080p mood %d: %.1f ms/frame',[Ord(M)+1,Timer.Elapsed.TotalMilliseconds/5]));
  end;
end;

procedure Run;
var
  DLL: HMODULE;
  Required: TRequired;
  Init: TInitialize;
  Finish: TUninitialize;
  GetTable: TGetTable;
begin
  Check(ParamCount>=1,'Pass the path to the production AUF2');
  if ParamCount>=2 then
  begin
    OutDir := ParamStr(2);
    ForceDirectories(OutDir);
  end;
  DLL := LoadLibrary(PWideChar(ParamStr(1)));
  Check(DLL<>0,'Cannot load AUF2: '+SysErrorMessage(GetLastError));
  try
    Required := GetProcAddress(DLL,'RequiredVersion');
    Init := GetProcAddress(DLL,'InitializePlugin');
    Finish := GetProcAddress(DLL,'UninitializePlugin');
    GetTable := GetProcAddress(DLL,'GetFilterPluginTable');
    Check(Assigned(Required) and Assigned(Init) and Assigned(Finish) and
      Assigned(GetTable),'Missing export');
    Check(Required()=2011600,'Incorrect required version');
    Check((Init(2011500)=0) and (Init(2011600)=1),'Version gate failed');
    try
      Table := GetTable();
      Check((Table<>nil) and (string(Table^.Name)='心理演出') and
        (string(Table^.Label_)='SYNC'),'Incorrect registration');
      Check((Table^.Flag=FILTER_FLAG_VIDEO or FILTER_FLAG_INPUT or FILTER_FLAG_USERDATA) and
        not Assigned(Table^.Func_Proc_Audio),'Incorrect generator flags or audio callback');
      BindItems;

      Scene.Width := 640;
      Scene.Height := 360;
      Scene.Rate := 30;
      Scene.Scale := 1;
      Video.Scene := @Scene;
      Video.Object_ := @Obj;
      Video.GetImageData := RejectInput;
      Video.SetImageData := ReceiveImage;
      Video.UserData := Table^.Func_Create(1);
      Check(Video.UserData<>nil,'Object creation failed');
      try
        TestEffects;
        TestControls;
        TestAnxietyDensity;
        TestElectricCurrentMotion;
        if ParamCount>=3 then Benchmark;
      finally
        Table^.Func_Destroy(1,Video.UserData);
      end;
    finally
      Finish();
    end;
  finally
    FreeLibrary(DLL);
  end;
end;

begin
  try
    Run;
    Writeln(Format('PASS: %d moods, %d patterns, timeline, alpha and controls.',
      [Ord(High(TMentalMood))+1,(Ord(High(TMentalMood))+1)*MENTAL_PATTERN_COUNT]));
  except
    on E: Exception do
    begin
      Writeln(E.ClassName+': '+E.Message);
      ExitCode := 1;
    end;
  end;
end.
