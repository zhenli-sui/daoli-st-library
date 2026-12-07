(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SerialFixedTemplateParse
 * 类型 (Type)           : FC（通信：定长报文模板字段抽取，含越界/类型校验）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4 通信·协议·数据格式
 * 功能 (Function)       : 老设备与仪表多用"定长帧"：字节偏移固定、字段按类型摆、
 *                         末尾校验。这类帧最容易出事的地方不是解析，而是**帧长不足
 *                         时仍然按偏移去取**——取到的其实是上一帧残留或缓冲区尾部的
 *                         随机字节，结果"看着像数"。本件把三件事做硬：① 先校验
 *                         nFrameLen 是否覆盖 [偏移, 偏移+长度)，不覆盖即拒绝；
 *                         ② 按大端拼装（协议默认），有符号类型做符号扩展；
 *                         ③ 输出原始整数与工程量两个值，缩放/偏移由入参给定，
 *                         便于同一模板复用到不同量程的点位。
 *                         现场价值：解析失败有明确原因码，不带病出数。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 Modbus 应用协议规范
 *                         （大端字节序、寄存器 16 位）与 IEC 61131-3 位串运算
 *                         独立实现；未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500 直接可用。
 * 接口约定 (Contract)   : nFieldType：0 U8 / 1 S8 / 2 U16 / 3 S16 / 4 U32 / 5 S32。
 *                         S8 用 INT 承载（负值已扩展到 16 位）；U32/S32 用 DINT 承载，
 *                         U32 超过 2^31 时呈负数（与 VarintDecode 口径一致）。
 *                         一律大端；小端设备请由适配层先翻转字节。
 * 轮次 (Round)          : AUTHOR-R128 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] aFrame     : ARRAY[0..63] OF BYTE ｜ 接收缓冲
// [IN   ] nFrameLen  : INT   ｜ 本帧有效长度
// [IN   ] nFieldOff  : INT   ｜ 字段起始偏移（0 基）
// [IN   ] nFieldLen  : INT   ｜ 字段字节数 1~4（须与类型匹配）
// [IN   ] nFieldType : INT   ｜ 0 U8 1 S8 2 U16 3 S16 4 U32 5 S32
// [IN   ] rScale     : REAL  ｜ 工程量缩放（值 = 原始 × rScale + rOffset）
// [IN   ] rOffset    : REAL  ｜ 工程量偏移
// [OUT  ] diRaw      : DINT  ｜ 原始整数（已符号扩展）
// [OUT  ] rValue     : REAL  ｜ 工程量
// [OUT  ] nReason    : INT   ｜ 0 成功 1 偏移越界 2 字段被截断 3 类型与长度不符
// [OUT  ] bOk        : BOOL  ｜ 解析成功
// 调用示例 / usage: nRc := FC_DL_SerialFixedTemplateParse(aFrame := aRx,
//     nFrameLen := nRxLen, nFieldOff := 6, nFieldLen := 2, nFieldType := 3,
//     rScale := 0.1, rOffset := 0.0, diRaw => diT, rValue => rTemp,
//     nReason => nWhy, bOk => bOk);
//   IF bOk AND (rTemp > 85.0) THEN 报超温 END_IF
//   越界/截断时不要沿用上一周期的 rValue，须显式置无效
// 扫描周期 / scan:   纯函数；随报文解析调用，固定 ≤4 次循环
// 运行环境 / env:   IEC 61131-3 标准 ST；BYTE→DWORD 拼装即可，
//                    CODESYS / TwinCAT 3 / 汇川 / S7-1500 通用
// 测试状态 / test:  待执行（仅过静态编译闸）
// -----------------------------------------------------------------------------
FUNCTION FC_DL_SerialFixedTemplateParse : INT
VAR_INPUT
    aFrame     : ARRAY[0..63] OF BYTE;
    nFrameLen  : INT;
    nFieldOff  : INT;
    nFieldLen  : INT;
    nFieldType : INT;
    rScale     : REAL;
    rOffset    : REAL;
END_VAR
VAR_OUTPUT
    diRaw   : DINT;
    rValue  : REAL;
    nReason : INT;
    bOk     : BOOL;
END_VAR
VAR
    i      : INT;
    dwAcc  : DWORD;
    nWant  : INT;
    bSigned: BOOL;
    dwSign : DWORD;
END_VAR

FC_DL_SerialFixedTemplateParse := 0;
diRaw := 0;
rValue := 0.0;
nReason := 0;
bOk := FALSE;

(* 1) 类型 ↔ 长度一致性先判，避免"类型对但长度错"的半解析 *)
CASE nFieldType OF
    0, 1: nWant := 1;
    2, 3: nWant := 2;
    4, 5: nWant := 4;
ELSE
    nWant := -1;
END_CASE

IF nWant < 0 THEN
    nReason := 3;
    FC_DL_SerialFixedTemplateParse := 3;
    RETURN;
END_IF
IF nFieldLen <> nWant THEN
    nReason := 3;
    FC_DL_SerialFixedTemplateParse := 3;
    RETURN;
END_IF

(* 2) 边界：帧长必须覆盖整个字段，否则拒绝（绝不读残留字节） *)
IF (nFieldOff < 0) OR (nFieldOff >= 64) OR (nFrameLen < 0) OR (nFrameLen > 64) THEN
    nReason := 1;
    FC_DL_SerialFixedTemplateParse := 1;
    RETURN;
END_IF
IF (nFieldOff + nFieldLen) > nFrameLen THEN
    nReason := 2;
    FC_DL_SerialFixedTemplateParse := 2;
    RETURN;
END_IF

(* 3) 大端拼装：先到的字节在高位 *)
dwAcc := 0;
FOR i := 0 TO nFieldLen - 1 DO
    dwAcc := SHL(dwAcc, 8) OR WORD_TO_DWORD(BYTE_TO_WORD(aFrame[nFieldOff + i]));
END_FOR

(* 4) 有符号类型：按字段宽度做符号扩展（4 字节本身满宽，无需扩展） *)
IF (nFieldType = 1) OR (nFieldType = 3) OR (nFieldType = 5) THEN
    bSigned := TRUE;
ELSE
    bSigned := FALSE;
END_IF

IF bSigned AND (nFieldLen < 4) THEN
    dwSign := SHL(INT_TO_DWORD(1), nFieldLen * 8 - 1);
    IF (dwAcc AND dwSign) <> 0 THEN
        dwAcc := dwAcc OR (16#FFFFFFFF - (SHL(INT_TO_DWORD(1), nFieldLen * 8) - 1));
    END_IF
END_IF

diRaw := DWORD_TO_DINT(dwAcc);
rValue := DINT_TO_REAL(diRaw) * rScale + rOffset;
bOk := TRUE;

END_FUNCTION
