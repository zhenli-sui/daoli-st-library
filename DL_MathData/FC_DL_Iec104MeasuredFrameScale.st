(*==============================================================================
 * 组件名称 (Component)  : FC_DL_Iec104MeasuredFrameScale
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4 通信协议·IEC 60870-5-104
 * 功能 (Function)       : 归一化测量值（NVA）与工程量互换。NVA 是 16 位有符号整数，
 *                         表示 −1 ~ +1−2^−15 的归一化值，除以 32768 得归一化量；映射到
 *                         工程量时按"对称量程"假设：eng = 中点 + 归一化 × 半量程。
 *                         直接按 raw/32767 再乘满量程会把负半轴整体偏移半个 LSB，
 *                         小信号区尤其明显，故统一用 32768。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 IEC 60870-5-101 第 7.2.6.6 节
 *                         归一化值定义（NVA，2^−15 分辨率）；独立实现。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；只用实数与整数运算。
 * 接口约定 (Contract)   : raw −32768~32767；量程 rMin<rMax；输出归一化 −1~1 与工程量。
 * 轮次 (Round)          : AUTHOR-R132 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] nRaw     : INT  ｜ 归一化原始值 −32768~32767
// [IN   ] rMin     : REAL ｜ 工程量程下限
// [IN   ] rMax     : REAL ｜ 工程量程上限
// [OUT  ] rNorm    : REAL ｜ 归一化值 −1~1
// [OUT  ] rEng     : REAL ｜ 工程量
// [OUT  ] bSaturated: BOOL｜ 原始值处于极值（疑似超量程）
// [OUT  ] bBad     : BOOL ｜ 入参非法
// [RET  ] 工程量    : REAL
// 计算口径 / formula: norm = raw/32768；eng = (rMin+rMax)/2 + norm·(rMax−rMin)/2
// 调用示例 / usage:
//   rE := FC_DL_Iec104MeasuredFrameScale(nRaw := 16384, rMin := -100.0, rMax := 100.0,
//   rNorm => rN, rEng => rE, bSaturated => bS, bBad => bB);   // → 50.0
// 扫描周期 / scan:  事件触发（每个归一化测量值解析时调用）
// 运行环境 / env:   IEC 61131-3 标准 ST；量程反向判非法，不取绝对值掩盖
// 测试状态 / test:  待执行（仅过静态编译闸，未做运行期核对）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_Iec104MeasuredFrameScale : REAL
VAR_INPUT
    nRaw : INT;    // 归一化原始值 / Raw normalized value
    rMin : REAL;   // 量程下限 / Range low
    rMax : REAL;   // 量程上限 / Range high
END_VAR
VAR_OUTPUT
    rNorm      : REAL;   // 归一化值 / Normalized value
    rEng       : REAL;   // 工程量 / Engineering value
    bSaturated : BOOL;   // 疑似饱和 / Suspected saturation
    bBad       : BOOL;   // 入参非法 / Bad input
END_VAR
VAR
    rHalf : REAL;        // 半量程 / Half span
    rMid  : REAL;        // 量程中点 / Range midpoint
END_VAR
VAR CONSTANT
    DL_NVA_FS : REAL := 32768.0;   // 归一化满量程 / Normalized full scale
    DL_RAW_MAX : INT := 32767;     // 原始上限 / Raw ceiling
    DL_RAW_MIN : INT := -32768;    // 原始下限 / Raw floor
END_VAR

FC_DL_Iec104MeasuredFrameScale := 0.0;
rNorm := 0.0;
rEng := 0.0;
bSaturated := FALSE;
bBad := FALSE;

IF NOT (rMin > -1.0E12 AND rMin < 1.0E12) OR NOT (rMax > -1.0E12 AND rMax < 1.0E12) THEN
    bBad := TRUE;
    RETURN;
END_IF;
IF rMax <= rMin THEN
    bBad := TRUE;
    RETURN;
END_IF;
IF (nRaw < DL_RAW_MIN) OR (nRaw > DL_RAW_MAX) THEN
    bBad := TRUE;
    RETURN;
END_IF;

rNorm := INT_TO_REAL(nRaw) / DL_NVA_FS;
IF rNorm > 1.0 THEN
    rNorm := 1.0;
ELSIF rNorm < -1.0 THEN
    rNorm := -1.0;
END_IF;

rHalf := (rMax - rMin) / 2.0;
rMid := (rMax + rMin) / 2.0;
rEng := rMid + rNorm * rHalf;

// 极值判定：接近 ±满量程说明已顶到量程边，工程量不可信
IF (nRaw >= DL_RAW_MAX) OR (nRaw <= DL_RAW_MIN + 1) THEN
    bSaturated := TRUE;
END_IF;

FC_DL_Iec104MeasuredFrameScale := rEng;
END_FUNCTION
