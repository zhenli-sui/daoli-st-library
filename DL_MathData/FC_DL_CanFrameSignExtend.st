(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CanFrameSignExtend
 * 类型 (Type)           : FC（位域符号扩展：无符号位型 → 有符号工程值）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4 通信·协议·数据格式
 * 功能 (Function)       : CAN 矩阵里的有符号信号是按"位宽补码"存的，取出的是
 *                         无符号原码。本件按位宽判符号位，在补码域里减去 2^n，
 *                         还原真实负值。例：10 位、值 0x3FF 应还原为 −1，
 *                         而不是 1023——这是温度、扭矩、功率信号最典型的错。
 *                         现场价值：负扭矩读成正扭矩，会让限扭保护彻底失效。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 ISO 11898-1（数据帧载荷）
 *                         与 SAE J1939-71（有符号参数以 2 的补码表示）独立实现；
 *                         未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500 直接可用；
 *                         纯整数运算，不依赖平台位型。
 * 接口约定 (Contract)   : 位宽限 1~31（32 位时 2^32 溢 DINT，需改用 LINT，本件不接）；
 *                         高于 nLen 的位一律视为脏数据先掩掉。
 * 轮次 (Round)          : AUTHOR-R126 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] dwRaw    : DWORD｜ 已按位宽取出的无符号原码
// [IN   ] nLen     : INT  ｜ 信号位宽 1~31
// [OUT  ] diSigned : DINT ｜ 还原后的有符号值（补码语义）
// [OUT  ] bNegative: BOOL ｜ 原码符号位为 1（结果为负）
// [OUT  ] bInvalid : BOOL ｜ 位宽越界
// 调用示例 / usage: FC_DL_CanFrameSignExtend(dwRaw := dwTorqueRaw, nLen := 10,
//   diSigned => diTorque, bNegative => bNeg, bInvalid => bBad);
//   rTorque := DINT_TO_REAL(diTorque) * 1.0;   // 单位 N·m，见矩阵
// 扫描周期 / scan:   纯函数；每信号每帧一次，耗时 <1µs
// 运行环境 / env:   IEC 61131-3 标准 ST；CODESYS / TwinCAT / 汇川 / S7-1500 通用
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_CanFrameSignExtend : INT
VAR_INPUT
    dwRaw : DWORD;
    nLen  : INT;
END_VAR
VAR_OUTPUT
    diSigned  : DINT;
    bNegative : BOOL;
    bInvalid  : BOOL;
END_VAR
VAR
    dwOne  : DWORD := 16#00000001;
    dwMask : DWORD;
    dwVal  : DWORD;
    dwSign : DWORD;
    diBase : DINT;
    diRng  : DINT;
END_VAR

FC_DL_CanFrameSignExtend := 0;
diSigned := 0;
bNegative := FALSE;
bInvalid := FALSE;

IF (nLen < 1) OR (nLen > 31) THEN
    bInvalid := TRUE;
ELSE
    (* 1) 低位掩码：(1<<nLen)-1 *)
    dwMask := SHL(dwOne, nLen) - dwOne;
    dwVal := dwRaw AND dwMask;
    (* 2) 符号位 = bit(nLen-1) *)
    dwSign := SHR(dwVal, nLen - 1) AND dwOne;
    diBase := DWORD_TO_DINT(dwVal);
    IF dwSign = dwOne THEN
        bNegative := TRUE;
        diRng := DWORD_TO_DINT(SHL(dwOne, nLen));
        diSigned := diBase - diRng;
    ELSE
        bNegative := FALSE;
        diSigned := diBase;
    END_IF
END_IF

END_FUNCTION
