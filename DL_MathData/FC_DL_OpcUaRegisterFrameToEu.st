(*==============================================================================
 * 组件名称 (Component)  : FC_DL_OpcUaRegisterFrameToEu
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4 通信协议·数据格式
 * 功能 (Function)       : 把线上读到的寄存器原值按声明的量程折算成工程量。OPC UA
 *                         服务器把设备寄存器透传上来时只给原始整数，量程信息在
 *                         属性里（EURange + 数据类型）。三处必须显式处理：① 原始
 *                         类型有符号/无符号，16#FFFF 在无符号是 65535、在有符号是
 *                         -1，同一串字节两个意思；② 现场用 16#8000 或全 F 表示
 *                         "断线/无效"，必须单独判掉，否则折算成一个合法温度；
 *                         ③ 超量程不能静默钳位，钳位后趋势图上是一条平线，看不出
 *                         传感器已经跑飞。本件把"无效/超量/正常"三分开报。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 OPC UA Part 3 §8.4 EURange
 *                         与 Part 8 §5.3.2 数据变量语义独立实现；未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500 直接可用。
 * 接口约定 (Contract)   : dwRaw 已按线上字节序由上层拼好；bSigned=TRUE 时按 16 位
 *                         补码解释低 16 位（32 位原值请置 bUse32）。bInvalidRaw
 *                         仅在 bCheckSentinel=TRUE 且原值命中哨兵值时置位。
 * 轮次 (Round)          : AUTHOR-R130 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] dwRaw        : DWORD｜ 寄存器原值
// [IN   ] bSigned      : BOOL ｜ 有符号解释
// [IN   ] bUse32       : BOOL ｜ 用 32 位原值（否则取低 16 位）
// [IN   ] bCheckSentinel : BOOL｜ 检查断线哨兵（16#8000 / 16#FFFF / 16#80000000）
// [IN   ] rRawMin      : REAL ｜ 原始量程下限
// [IN   ] rRawMax      : REAL ｜ 原始量程上限
// [IN   ] rEuMin       : REAL ｜ 工程量下限
// [IN   ] rEuMax       : REAL ｜ 工程量上限
// [OUT  ] rEu          : REAL ｜ 折算结果（无效/越界时按下限给出，须配合标志用）
// [OUT  ] rResolution  : REAL ｜ 分辨率 = EU 跨度 / 原始跨度
// [OUT  ] rPercent     : REAL ｜ 量程百分比
// [OUT  ] bOutOfRange  : BOOL ｜ 原值超出声明量程
// [OUT  ] bInvalidRaw  : BOOL ｜ 命中断线哨兵
// [OUT  ] bBad         : BOOL ｜ 量程非法（上限≤下限）
// [RET  ] 折算值       : REAL
// 计算口径 / formula: eu = euMin + (raw - rawMin) * (euMax-euMin)/(rawMax-rawMin)
// 调用示例 / usage: r := FC_DL_OpcUaRegisterFrameToEu(dwRaw := dwReg, bSigned := FALSE,
//   bUse32 := FALSE, bCheckSentinel := TRUE, rRawMin := 0.0, rRawMax := 65535.0,
//   rEuMin := -40.0, rEuMax := 120.0, rEu => rVal, rResolution => rRes,
//   rPercent => rPct, bOutOfRange => bOR, bInvalidRaw => bInv, bBad => bBd);
// 扫描周期 / scan:  FUNCTION 无状态；每次读响应解析后调用
// 运行环境 / env:   IEC 61131-3 标准 ST；REAL 运算，跨平台一致
// 测试状态 / test:  待执行（仅过静态编译闸，未做运行期验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_OpcUaRegisterFrameToEu : REAL
VAR_INPUT
    dwRaw          : DWORD;
    bSigned        : BOOL;
    bUse32         : BOOL;
    bCheckSentinel : BOOL;
    rRawMin        : REAL;
    rRawMax        : REAL;
    rEuMin         : REAL;
    rEuMax         : REAL;
END_VAR
VAR_OUTPUT
    rEu         : REAL;
    rResolution : REAL;
    rPercent    : REAL;
    bOutOfRange : BOOL;
    bInvalidRaw : BOOL;
    bBad        : BOOL;
END_VAR
VAR
    rRaw   : REAL;
    rSpan  : REAL;
    nLo16  : DINT;
    nRem   : DINT;
END_VAR

FC_DL_OpcUaRegisterFrameToEu := 0.0;
rEu := rEuMin;
rResolution := 0.0;
rPercent := 0.0;
bOutOfRange := FALSE;
bInvalidRaw := FALSE;
bBad := FALSE;

IF rRawMax <= rRawMin THEN
    bBad := TRUE;
    RETURN;
END_IF;

// 哨兵判定：先判，再折算
IF bCheckSentinel THEN
    IF bUse32 THEN
        IF (dwRaw = 16#80000000) OR (dwRaw = 16#FFFFFFFF) OR (dwRaw = 16#7FFFFFFF) THEN
            bInvalidRaw := TRUE;
        END_IF;
    ELSE
        IF (dwRaw AND 16#FFFF) = 16#8000 THEN
            bInvalidRaw := TRUE;
        END_IF;
        IF (dwRaw AND 16#FFFF) = 16#FFFF THEN
            bInvalidRaw := TRUE;
        END_IF;
    END_IF;
END_IF;

IF bInvalidRaw THEN
    RETURN;
END_IF;

// 原值取出（有符号按补码扩）
IF bUse32 THEN
    IF bSigned THEN
        rRaw := DWORD_TO_DINT(dwRaw);
        rRaw := DINT_TO_REAL(rRaw);
    ELSE
        rRaw := DWORD_TO_REAL(dwRaw);
    END_IF;
ELSE
    nLo16 := DWORD_TO_DINT(dwRaw AND 16#FFFF);
    IF bSigned AND (nLo16 >= 32768) THEN
        nLo16 := nLo16 - 65536;
    END_IF;
    rRaw := DINT_TO_REAL(nLo16);
END_IF;

rSpan := rRawMax - rRawMin;
rResolution := (rEuMax - rEuMin) / rSpan;

IF (rRaw < rRawMin) OR (rRaw > rRawMax) THEN
    bOutOfRange := TRUE;
END_IF;

rPercent := (rRaw - rRawMin) * 100.0 / rSpan;
rEu := rEuMin + (rRaw - rRawMin) * rResolution;

FC_DL_OpcUaRegisterFrameToEu := rEu;
END_FUNCTION
