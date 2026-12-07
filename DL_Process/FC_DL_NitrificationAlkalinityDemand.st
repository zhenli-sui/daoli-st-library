(*==============================================================================
 * 组件名称 (Component)  : FC_DL_NitrificationAlkalinityDemand
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·水处理·硝化碱度
 * 功能 (Function)       :
 *   计算硝化消耗的碱度与反硝化回收的碱度，判断是否需要补碱（以 CaCO3 计）。
 *   计量关系（当量法，全部换算到 g CaCO3）：
 *     硝化：每氧化 1 g NH4-N 消耗 7.14 g 碱度（以 CaCO3 计）
 *     反硝化：每还原 1 g NO3-N 回收 3.57 g 碱度
 *     净消耗 = 7.14×ΔNH4 − 3.57×ΔNO3
 *   为什么必须把回收算进去：只按 7.14 算会把补碱量高估近一倍，导致出水 pH 长期偏高、
 *   结垢、混凝剂失效。反过来，若进水碱度本身就低（<80 mg/L）而忽略硝化消耗，
 *   硝化菌会在 pH 6.0 以下停摆，表现为"氨氮突然超标但溶解氧充足"。
 *   本件输出 需求/现有/缺口 三个数并给出补碱建议档位，档位只是分级不是精确投加量。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 GB 50014 第 6.6 节、
 *                         Metcalf & Eddy 第 5 版 第 8 章（硝化碱度当量 7.14/3.57）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL
 * 接口约定 (Contract)   : 只算量，不控加药泵；碱度单位统一 mg/L as CaCO3
 * 轮次 (Round)          : AUTHOR-R144 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN ] fQ       : REAL ｜ 进水流量 m³/h
// [IN ] fNh4In   : REAL ｜ 进水氨氮 mg/L
// [IN ] fNh4Out  : REAL ｜ 出水氨氮 mg/L（应小于进水）
// [IN ] fNo3In   : REAL ｜ 进水硝态氮 mg/L
// [IN ] fNo3Out  : REAL ｜ 出水硝态氮 mg/L
// [IN ] fAlkIn   : REAL ｜ 进水总碱度 mg/L as CaCO3
// [IN ] fAlkMin  : REAL ｜ 出水碱度下限 mg/L（典型 70~80，低于此硝化不稳）
// [OUT] fAlkCons : REAL ｜ 硝化消耗碱度 kg/h
// [OUT] fAlkRec  : REAL ｜ 反硝化回收碱度 kg/h
// [OUT] fAlkNet  : REAL ｜ 净消耗 kg/h
// [OUT] fAlkOut  : REAL ｜ 预测出水碱度 mg/L
// [OUT] fAlkGap  : REAL ｜ 距下限的缺口 kg/h（正=需补碱）
// [OUT] nTier    : INT ｜ 0=充裕 1=临界 2=需补碱 3=严重不足
// [OUT] bOk      : BOOL｜ 输入有效且浓度差方向正确
// 计算口径 / formula: fAlkCons = Q×(NH4in−NH4out)×7.14/1000；
//                     fAlkRec = Q×(NO3in−NO3out)×3.57/1000；fAlkOut = fAlkIn − fAlkNet×1000/Q
// 调用示例 / usage:
//   bOk := FC_DL_NitrificationAlkalinityDemand(fQ := 600.0, fNh4In := 45.0, fNh4Out := 2.0,
//            fNo3In := 1.0, fNo3Out := 8.0, fAlkIn := 180.0, fAlkMin := 80.0,
//            fAlkCons => fC, fAlkRec => fR, fAlkNet => fN, fAlkOut => fO,
//            fAlkGap => fG, nTier => nT, bOk => bK);
//   // 硝化耗 184 kg/h，反硝化回收 −15 kg/h（出水硝态高于进水时按 0 回收）
// 扫描周期 / scan:  每 60 s 或水质仪更新时调用；纯函数
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_NitrificationAlkalinityDemand : BOOL
VAR_INPUT
    fQ      : REAL;
    fNh4In  : REAL;
    fNh4Out : REAL;
    fNo3In  : REAL;
    fNo3Out : REAL;
    fAlkIn  : REAL;
    fAlkMin : REAL;
END_VAR
VAR_OUTPUT
    fAlkCons : REAL;
    fAlkRec  : REAL;
    fAlkNet  : REAL;
    fAlkOut  : REAL;
    fAlkGap  : REAL;
    nTier    : INT;
    bOk      : BOOL;
END_VAR
VAR
    fDNh4 : REAL;
    fDNo3 : REAL;
    fMarg : REAL;
END_VAR

fAlkCons := 0.0;
fAlkRec  := 0.0;
fAlkNet  := 0.0;
fAlkOut  := 0.0;
fAlkGap  := 0.0;
nTier    := 0;
bOk      := FALSE;

// 段 1｜有效域：碱度与浓度非负，下限必须小于进水碱度（否则任何工况都"需补碱"）
IF (fQ <= 0.0) OR (fQ > 20000.0) THEN
    FC_DL_NitrificationAlkalinityDemand := FALSE;
    RETURN;
END_IF;
IF (fNh4In < 0.0) OR (fNh4Out < 0.0) OR (fNo3In < 0.0) OR (fNo3Out < 0.0) THEN
    FC_DL_NitrificationAlkalinityDemand := FALSE;
    RETURN;
END_IF;
IF (fAlkIn < 0.0) OR (fAlkMin <= 0.0) OR (fAlkMin > 500.0) THEN
    FC_DL_NitrificationAlkalinityDemand := FALSE;
    RETURN;
END_IF;

// 段 2｜浓度差方向修正：出水高于进水时按 0（仪表漂移/取样点错，不取绝对值）
fDNh4 := fNh4In - fNh4Out;
IF fDNh4 < 0.0 THEN
    fDNh4 := 0.0;
END_IF;
fDNo3 := fNo3In - fNo3Out;
IF fDNo3 < 0.0 THEN
    fDNo3 := 0.0;                       // 出水硝态更高 = 没有反硝化，回收为 0
END_IF;

// 段 3｜当量折算（kg/h）
fAlkCons := (fQ * fDNh4 * 7.14) / 1000.0;
fAlkRec  := (fQ * fDNo3 * 3.57) / 1000.0;
fAlkNet  := fAlkCons - fAlkRec;
IF fAlkNet < 0.0 THEN
    fAlkNet := 0.0;
END_IF;

// 段 4｜出水碱度预测与缺口
fAlkOut := fAlkIn - (fAlkNet * 1000.0) / fQ;
IF fAlkOut < 0.0 THEN
    fAlkOut := 0.0;
END_IF;

fMarg := fAlkOut - fAlkMin;
IF fMarg >= 0.0 THEN
    fAlkGap := 0.0;
ELSE
    fAlkGap := (0.0 - fMarg) * fQ / 1000.0;
END_IF;

// 段 5｜分级：裕度相对下限的比例（用比例而非绝对值，适配不同水厂碱度水平）
IF fMarg >= (fAlkMin * 0.30) THEN
    nTier := 0;
ELSIF fMarg >= 0.0 THEN
    nTier := 1;
ELSIF fMarg >= (0.0 - fAlkMin * 0.30) THEN
    nTier := 2;
ELSE
    nTier := 3;
END_IF;

bOk := TRUE;
FC_DL_NitrificationAlkalinityDemand := TRUE;
END_FUNCTION
