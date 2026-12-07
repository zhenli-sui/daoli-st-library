(*==============================================================================
 * 组件名称 (Component)  : FC_DL_MineWaterInflowBalanceCalc
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·矿山井下排水
 * 功能 (Function)       :
 *   最大涌水期水仓容积平衡核算：按最大涌水量与泵组能力推算缓冲时间，
 *   并给出规程要求的最小水仓有效容积。
 *   ① 缓冲时间的分母是「最大涌水量 − 泵组总能力」，不是最大涌水量：
 *      用后者会把 4 小时缓冲算成 12 小时，暴雨期水仓漫溢直接淹井；
 *   ② 规程要求水仓有效容积 ≥ 8 小时正常涌水量（有专用防水闸门时可减半），
 *      这是下限而非设计值，实际还须容纳最大涌水期差额；
 *   ③ 泵组能力应以「实际可投入台数 × 单泵实际排量」计，扬程余量不足时
 *      单泵排量会掉 20~30%，用铭牌值会系统性高估。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据《煤矿安全规程》(2016)
 *                         第 276 条（水仓有效容积 8 小时正常涌水量）；GB 50451-2019
 *                         第 6.2 节（排水系统能力校核）；《矿山机械》第 4 章
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；REAL 需 IEEE754
 * 接口约定 (Contract)   : 流量 m³/h，容积 m³，时间 h
 * 轮次 (Round)          : AUTHOR-R140 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN ] rNormalInflow : REAL ｜ 正常涌水量 m³/h
// [IN ] rMaxInflow    : REAL ｜ 最大涌水量 m³/h（雨季/断层突水）
// [IN ] rPumpTotal    : REAL ｜ 泵组可投入总排量 m³/h（实际值非铭牌）
// [IN ] rSumpEffVol   : REAL ｜ 水仓有效容积 m³
// [IN ] bFloodGate    : BOOL ｜ 是否设专用防水闸门（容积要求可减半）
// [OUT] rBufferHours  : REAL ｜ 最大涌水期缓冲时间 h（能力不足时为 0）
// [OUT] rMinVolume    : REAL ｜ 规程最小有效容积 m³
// [OUT] rVolumeGap    : REAL ｜ 容积缺口 m³（0 表示满足）
// [OUT] rPumpDeficit  : REAL ｜ 泵能力缺口 m³/h
// [OUT] bOk           : BOOL ｜ 时间与容积双达标
// [OUT] bBad          : BOOL ｜ 入参非法
// [RET] 可用          : BOOL（非 bBad）
// 计算口径 / formula: Tbuf = Veff/(Qmax-Qpump)（Qmax>Qpump 时）；
//                     Vmin = 8*Qnormal（有闸门 ×0.5）
// 调用示例 / usage:
//   bOk := FC_DL_MineWaterInflowBalanceCalc(rNormalInflow := 180.0, rMaxInflow := 420.0,
//            rPumpTotal := 450.0, rSumpEffVol := 1500.0, bFloodGate := FALSE,
//            rBufferHours => rT, rMinVolume => rV, rVolumeGap => rG,
//            rPumpDeficit => rPd, bOk => bO, bBad => bB);
// 扫描周期 / scan:  雨季前专项核算；涌水量或泵组变动时重算
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_MineWaterInflowBalanceCalc : BOOL
VAR_INPUT
    rNormalInflow : REAL;   // 正常涌水 / Normal inflow
    rMaxInflow    : REAL;   // 最大涌水 / Peak inflow
    rPumpTotal    : REAL;   // 泵组总排量 / Total pump capacity
    rSumpEffVol   : REAL;   // 水仓有效容积 / Effective sump volume
    bFloodGate    : BOOL;   // 防水闸门 / Flood gate available
END_VAR
VAR_OUTPUT
    rBufferHours : REAL;   // 缓冲时间 / Buffer hours
    rMinVolume   : REAL;   // 最小容积 / Minimum volume
    rVolumeGap   : REAL;   // 容积缺口 / Volume gap
    rPumpDeficit : REAL;   // 泵能力缺口 / Pump capacity deficit
    bOk          : BOOL;   // 双达标 / All ok
    bBad         : BOOL;   // 入参非法 / Bad input
END_VAR
VAR
    rNet : REAL;           // 净排水能力 / Net capacity
END_VAR
VAR CONSTANT
    DL_HOURS_REQ : REAL := 8.0;    // 规程小时数
    DL_HALF      : REAL := 0.5;    // 有闸门减半
END_VAR

FC_DL_MineWaterInflowBalanceCalc := FALSE;
rBufferHours := 0.0; rMinVolume := 0.0; rVolumeGap := 0.0; rPumpDeficit := 0.0;
bOk := FALSE; bBad := FALSE;

// 段 1｜入参校验：最大 ≥ 正常，泵组与容积为正
IF (rNormalInflow < 0.0) OR (rMaxInflow < rNormalInflow) OR (rPumpTotal <= 0.0) OR
   (rSumpEffVol <= 0.0) THEN
    bBad := TRUE;
    RETURN;
END_IF;

// 段 2｜最大涌水期净排水能力
rNet := rPumpTotal - rMaxInflow;
IF rNet > 0.0 THEN
    rBufferHours := rSumpEffVol / rNet;
    rPumpDeficit := 0.0;
ELSE
    rBufferHours := 0.0;          // 无缓冲，水仓随注随涨
    rPumpDeficit := -rNet;        // 缺口取正
END_IF;

// 段 3｜规程最小有效容积
rMinVolume := rNormalInflow * DL_HOURS_REQ;
IF bFloodGate THEN
    rMinVolume := rMinVolume * DL_HALF;
END_IF;

// 段 4｜缺口与结论
IF rSumpEffVol >= rMinVolume THEN
    rVolumeGap := 0.0;
ELSE
    rVolumeGap := rMinVolume - rSumpEffVol;
END_IF;

bOk := (rPumpDeficit = 0.0) AND (rVolumeGap = 0.0);
FC_DL_MineWaterInflowBalanceCalc := TRUE;
END_FUNCTION
