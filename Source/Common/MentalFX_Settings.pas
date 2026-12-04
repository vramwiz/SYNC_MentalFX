unit MentalFX_Settings;

// Copyright (c) 2026 VRAMの魔術師
// SPDX-License-Identifier: GPL-3.0-only
// 心理状態ごとの配色と背景の設計、編集項目から受け取るフレーム設定。

interface

type
  // 選択値はAviUtl2のプロジェクトに保存される。項目を追加するときは末尾へ置く。
  TMentalMood = (mmJoy, mmHappiness, mmRelief, mmFlutter, mmLonging, mmExcitement,
    mmAnger, mmSadness, mmDejection, mmAnxiety, mmFear, mmDespair, mmDisgust,
    mmSurprise, mmShock, mmConfusion, mmPerplexity, mmTension, mmPanic, mmResolve,
    mmIntimidation, mmMadness, mmApathy, mmStunned, mmElectricCurrent);

  TMentalSettings = record
    Mood: TMentalMood;
    Pattern: Integer;
    ShowBackground: Boolean;
    BackgroundColor, Color1, Color2: Cardinal;
    CenterX, CenterY, Strength, Density, Speed: Double;
  end;

  TBackgroundForm = (bfRadiant, bfMist, bfCanopy, bfFloor, bfTunnel, bfDiagonal);

  TMentalPalette = record
    Background, Ink, Accent: Cardinal;
    Form: TBackgroundForm;
  end;

const
  MENTAL_AUTO_COLOR = $808080;
  MENTAL_PATTERN_COUNT = 2;
  MENTAL_MAX_SIDE = 8192;
  MENTAL_MAX_PIXELS = 33554432;

  MENTAL_NAMES: array[TMentalMood] of PWideChar = (
    '喜び', '幸福', '安心', 'ときめき', '憧れ', '興奮', '怒り', '悲しみ',
    '落胆', '不安', '恐怖', '絶望', '嫌悪', '驚き', '衝撃', '混乱',
    '困惑', '緊張', '焦り', '決意', '威圧', '狂気', '無気力', '呆然', '電流が走る');

  MENTAL_PALETTES: array[TMentalMood] of TMentalPalette = (
    (Background:$FFCF66; Ink:$F4A523; Accent:$FFF9D8; Form:bfRadiant),
    (Background:$FFCFD9; Ink:$F185AC; Accent:$FFF5DC; Form:bfMist),
    (Background:$A8DED3; Ink:$40968E; Accent:$E8FFEE; Form:bfFloor),
    (Background:$FAAAC8; Ink:$DE497E; Accent:$FFF1D9; Form:bfRadiant),
    (Background:$B6B0F0; Ink:$9869DC; Accent:$FFF2BA; Form:bfMist),
    (Background:$ED8138; Ink:$D93938; Accent:$FFF07B; Form:bfRadiant),
    (Background:$30101B; Ink:$FF3511; Accent:$FFCC28; Form:bfTunnel),
    (Background:$416689; Ink:$6FAACD; Accent:$D5F0FF; Form:bfCanopy),
    (Background:$494360; Ink:$27243D; Accent:$9389A8; Form:bfCanopy),
    (Background:$514A70; Ink:$252238; Accent:$AD9BC5; Form:bfMist),
    (Background:$2F2949; Ink:$0A0715; Accent:$9B739D; Form:bfTunnel),
    (Background:$28223A; Ink:$0D0A14; Accent:$605277; Form:bfFloor),
    (Background:$697046; Ink:$343125; Accent:$BDC66F; Form:bfTunnel),
    (Background:$ECE2D4; Ink:$251C32; Accent:$FFF9EC; Form:bfRadiant),
    (Background:$302F76; Ink:$8585FF; Accent:$F1F8FF; Form:bfTunnel),
    (Background:$8875BA; Ink:$452D72; Accent:$E8CFFB; Form:bfTunnel),
    (Background:$85869E; Ink:$4B4968; Accent:$DDD6F1; Form:bfMist),
    (Background:$303D58; Ink:$111A30; Accent:$E5CC94; Form:bfDiagonal),
    (Background:$8F3F51; Ink:$351A36; Accent:$FFC698; Form:bfDiagonal),
    (Background:$234B72; Ink:$458DC5; Accent:$C6FAFF; Form:bfTunnel),
    (Background:$46253F; Ink:$160F29; Accent:$B46B97; Form:bfFloor),
    (Background:$8C355D; Ink:$140E26; Accent:$F9A491; Form:bfTunnel),
    (Background:$9497A0; Ink:$666878; Accent:$D5D6D9; Form:bfCanopy),
    (Background:$779BB7; Ink:$4D83AC; Accent:$E8FBFF; Form:bfTunnel),
    (Background:$0B2337; Ink:$28BFFF; Accent:$ECFFFF; Form:bfTunnel));

implementation

end.
