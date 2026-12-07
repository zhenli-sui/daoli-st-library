(*==============================================================================
 * 组件名称 (Component)  : FC_DL_AnoxicZoneHrtCalc
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·水处理·缺氧区
 * 功能 (Function)       :
 *   缺氧区水力停留时间（HRT）双向换算：由池容算实际 HRT，或由目标 HRT 反算所需池容。
 *   为什么单列一件：HRT 是反硝化的第一性参数（一般 1.0~2.0 h），但现场报"缺氧区不够"
 *   时，十次有七次是把**总池容**当**有效池容**用——沉淀污泥占的体积、超高、
 *   内回流带来的空气带入导致的无效区都要扣掉。本件强制区分"几何池容"与
 *   "有效池容"，有效系数默认 0.90，并要求调用方显式给出，避免默认值被当成事实。
 *   同时按内回流比折算"实际过流流量"：内回流 q 从好氧段回到缺氧段，
 *   缺氧区实际过流是 Q×(1+R内)，只用 Q 算会把 HRT 高估 1~3 倍。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据《室外排水设计标准》GB 50014
 *                         第 6.6.2 条（缺氧区停留时间）与 Metcalf & Eddy 第 8 章
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL
 * 接口约定 (Contract)   : 两种模式由 bModeVolNeeded 选择；不做控制，只出数
 * 轮次 (Round)          : AUTHOR-R144 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN ] fQ        : REAL ｜ 进水流量 m³/h
// [IN ] fVolGeom  : REAL ｜ 缺氧区几何池容 m³
// [IN ] fEffRatio : REAL ｜ 有效容积系数 0.5..1.0（扣除死区/污泥占位）
// [IN ] fRInternal: REAL ｜ 内回流比（相对进水，0..4，典型 1.5~3.0）
// [IN ] fHrtTarget: REAL ｜ 目标 HRT h（0.5..8.0）
// [IN ] bModeVolNeeded : BOOL｜ TRUE=由目标 HRT 反算池容；FALSE=由池容算 HRT
// [OUT] fFlowThru : REAL ｜ 缺氧区实际过流 m³/h = Q×(1+R内)
// [OUT] fVolEff   : REAL ｜ 有效池容 m³
// [OUT] fHrtH     : REAL ｜ 实际 HRT h
// [OUT] fVolNeed  : REAL ｜ 达到目标 HRT 所需**几何**池容 m³
// [OUT] fShort    : REAL ｜ 池容缺口 m³（正=不足，负=富余）
// [OUT] bHrtOk    : BOOL｜ 实际 HRT ≥ 目标 HRT
// [OUT] bInputOk  : BOOL｜ 输入在有效域内
// 计算口径 / formula: fFlowThru = Q×(1+R)；fVolEff = fVolGeom×fEffRatio；
//                     fHrtH = fVolEff/fFlowThru；fVolNeed = Q×(1+R)×HrtTarget/fEffRatio
// 调用示例 / usage:
//   bOk := FC_DL_AnoxicZoneHrtCalc(fQ := 500.0, fVolGeom := 900.0, fEffRatio := 0.90,
//            fRInternal := 2.0, fHrtTarget := 1.5, bModeVolNeeded := FALSE,
//            fFlowThru => fFt, fVolEff => fVe, fHrtH => fH, fVolNeed => fVn,
//            fShort => fS, bHrtOk => bHo, bInputOk => bIo);
//   // 500×3=1500 m³/h 过流，有效 810 m³ → HRT 0.54 h，远低于 1.5 h，fShort≈1690 m³
// 扫描周期 / scan:  设计校核或工况变化时调用；纯函数
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_AnoxicZoneHrtCalc : BOOL
VAR_INPUT
    fQ           : REAL;
    fVolGeom     : REAL;
    fEffRatio    : REAL;
    fRInternal   : REAL;
    fHrtTarget   : REAL;
    bModeVolNeeded : BOOL;
END_VAR
VAR_OUTPUT
    fFlowThru : REAL;
    fVolEff   : REAL;
    fHrtH     : REAL;
    fVolNeed  : REAL;
    fShort    : REAL;
    bHrtOk    : BOOL;
    bInputOk  : BOOL;
END_VAR

fFlowThru := 0.0;
fVolEff   := 0.0;
fHrtH     := 0.0;
fVolNeed  := 0.0;
fShort    := 0.0;
bHrtOk    := FALSE;
bInputOk  := FALSE;

// 段 1｜输入有效域：有效系数必须落在 0.5..1.0，超出说明参数抄错（0.09 之类）
IF (fQ <= 0.0) OR (fQ > 20000.0) THEN
    FC_DL_AnoxicZoneHrtCalc := FALSE;
    RETURN;
END_IF;
IF (fEffRatio < 0.5) OR (fEffRatio > 1.0) THEN
    FC_DL_AnoxicZoneHrtCalc := FALSE;
    RETURN;
END_IF;
IF (fRInternal < 0.0) OR (fRInternal > 4.0) THEN
    FC_DL_AnoxicZoneHrtCalc := FALSE;
    RETURN;
END_IF;
IF (fHrtTarget < 0.1) OR (fHrtTarget > 8.0) THEN
    FC_DL_AnoxicZoneHrtCalc := FALSE;
    RETURN;
END_IF;
bInputOk := TRUE;

// 段 2｜实际过流与有效池容
fFlowThru := fQ * (1.0 + fRInternal);
fVolEff   := fVolGeom * fEffRatio;
IF fVolEff < 0.0 THEN
    fVolEff := 0.0;
END_IF;

// 段 3｜正向：HRT
IF fFlowThru > 0.0 THEN
    fHrtH := fVolEff / fFlowThru;
ELSE
    fHrtH := 0.0;
END_IF;

// 段 4｜反向：所需几何池容（含有效系数回推，避免"按有效池容买池子"的低级错）
fVolNeed := (fFlowThru * fHrtTarget) / fEffRatio;
fShort   := fVolNeed - fVolGeom;

bHrtOk := (fHrtH >= fHrtTarget);
IF bModeVolNeeded THEN
    // 反算模式下，把所需池容作为主输出，HRT 输出仍按当前池容给（便于对照）
    bHrtOk := (fShort <= 0.0);
END_IF;

FC_DL_AnoxicZoneHrtCalc := TRUE;
END_FUNCTION
