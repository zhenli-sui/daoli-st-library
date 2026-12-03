(*==============================================================================
 * 组件名称 (Component)  : FB_DL_BessThermalRunawayGuard
 * 类型 (Type)           : FB（储能：热失控多特征评分预警，跳闸锁存）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·储能
 * 功能 (Function)       : 热失控不是"温度到了才发生"，它的前兆是**多特征同时异常**：
 *                         温升速率异常、单体电压异常跌落、可燃气检出。只盯温度会晚
 *                         几分钟——那几分钟足够一个簇烧穿。本件按四类特征加权打分
 *                         （温度绝对值、温升速率、单体压降、气体探测），输出连续
 *                         等级 0~3，并按贡献位图指出"是哪个特征在推高等级"，便于
 *                         运维区分"传感器坏了"还是"真出事"。等级 3（跳闸）锁存，
 *                         必须人工复位，防止数值回落即自动复电。
 *                         现场价值：把热失控预警从单点阈值升级为多证据评分，且可解释。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 GB/T 36276 电池热失控
 *                         试验与预警要求、NFPA 855 储能系统热失控探测（温度/电压/
 *                         气体）多判据思路独立实现；未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500 直接可用。
 * 接口约定 (Contract)   : 评分为各特征分值之和（0~8），等级阈值 2/4/6。
 *                         nContrib 位：bit0 温度高 bit1 温升快 bit2 单体压降 bit3 气体。
 *                         bReset 上升沿清除跳闸锁存，等级随之回落（不保留历史最高级）。
 * 轮次 (Round)          : AUTHOR-R128 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] rTempMax        : REAL ｜ 最高单体温度（℃）
// [IN   ] rTempRisePerMin : REAL ｜ 温升速率（K/min，由上层按分钟窗口计算）
// [IN   ] rCellVDelta     : REAL ｜ 近窗口单体电压变化（V，负值为跌落）
// [IN   ] bGasDetect      : BOOL ｜ 可燃气体/烟雾探测动作
// [IN   ] bReset          : BOOL ｜ 人工复位（上升沿）
// [IN   ] rTempHigh       : REAL ｜ 高温起点（℃），建议 55.0
// [IN   ] rRiseWarn       : REAL ｜ 温升预警阈值（K/min），建议 1.0
// [IN   ] rRiseAlarm      : REAL ｜ 温升告警阈值（K/min），建议 3.0
// [IN   ] rDropAlarm      : REAL ｜ 单体压降告警（V），建议 0.15
// [OUT  ] nLevel          : INT  ｜ 0 正常 1 预警 2 告警 3 跳闸（锁存）
// [OUT  ] nScore          : INT  ｜ 综合评分 0~8
// [OUT  ] nContrib        : INT  ｜ 特征贡献位图
// [OUT  ] bTrip           : BOOL ｜ 跳闸输出（锁存）
// [OUT  ] bLatched        : BOOL ｜ 处于锁存态
// [OUT  ] bValid          : BOOL ｜ 输入有效
// 调用示例 / usage: fbGuard(rTempMax := rTmax, rTempRisePerMin := rRise,
//     rCellVDelta := rDv, bGasDetect := bGas, bReset := bResetBtn,
//     rTempHigh := 55.0, rRiseWarn := 1.0, rRiseAlarm := 3.0, rDropAlarm := 0.15);
//   IF fbGuard.bTrip THEN 断簇主回路并启动消防联动 END_IF
//   IF fbGuard.bLatched AND fbGuard.nScore < 4 THEN 允许现场检查后复位 END_IF
// 扫描周期 / scan:   有状态（边沿记忆 + 锁存）；每周期调用，周期 100~500ms
// 运行环境 / env:   IEC 61131-3 标准 ST；仅比较与整数运算，
//                    CODESYS / TwinCAT 3 / 汇川 / S7-1500 通用
// 测试状态 / test:  待执行（仅过静态编译闸）
// -----------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_BessThermalRunawayGuard
VAR_INPUT
    rTempMax        : REAL;
    rTempRisePerMin : REAL;
    rCellVDelta     : REAL;
    bGasDetect      : BOOL;
    bReset          : BOOL;
    rTempHigh       : REAL;
    rRiseWarn       : REAL;
    rRiseAlarm      : REAL;
    rDropAlarm      : REAL;
END_VAR
VAR_OUTPUT
    nLevel   : INT;
    nScore   : INT;
    nContrib : INT;
    bTrip    : BOOL;
    bLatched : BOOL;
    bValid   : BOOL;
END_VAR
VAR
    bResetPrev : BOOL;
    nSc        : INT;
END_VAR

bValid := (rTempHigh > 0.0) AND (rRiseAlarm > rRiseWarn) AND (rDropAlarm > 0.0);
IF NOT bValid THEN
    nLevel := 0;
    nScore := 0;
    nContrib := 0;
    RETURN;
END_IF

(* 1) 复位：上升沿清锁存（降级为允许，不等于自动复电，复电仍由外部联锁决定） *)
IF bReset AND NOT bResetPrev THEN
    bLatched := FALSE;
    bTrip := FALSE;
END_IF
bResetPrev := bReset;

(* 2) 四类特征分别计分，并记录贡献位 *)
nSc := 0;
nContrib := 0;

IF rTempMax >= rTempHigh THEN
    nSc := nSc + 2;
    nContrib := nContrib OR 1;
END_IF

IF rTempRisePerMin >= rRiseAlarm THEN
    nSc := nSc + 2;
    nContrib := nContrib OR 2;
ELSIF rTempRisePerMin >= rRiseWarn THEN
    nSc := nSc + 1;
    nContrib := nContrib OR 2;
END_IF

IF rCellVDelta <= (0.0 - rDropAlarm) THEN
    nSc := nSc + 2;
    nContrib := nContrib OR 4;
END_IF

IF bGasDetect THEN
    nSc := nSc + 2;
    nContrib := nContrib OR 8;
END_IF

nScore := nSc;

(* 3) 分级：2 预警、4 告警、6 及以上跳闸 *)
IF nSc >= 6 THEN
    nLevel := 3;
    bLatched := TRUE;
ELSIF nSc >= 4 THEN
    nLevel := 2;
ELSIF nSc >= 2 THEN
    nLevel := 1;
ELSE
    nLevel := 0;
END_IF

(* 4) 锁存优先：一旦跳闸，等级不回落到 3 以下，直到人工复位 *)
IF bLatched THEN
    nLevel := 3;
    bTrip := TRUE;
ELSE
    bTrip := FALSE;
END_IF

END_FUNCTION_BLOCK
