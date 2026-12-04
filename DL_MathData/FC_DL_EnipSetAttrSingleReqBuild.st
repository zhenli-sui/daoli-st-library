(*==============================================================================
 * 组件名称 (Component)  : FC_DL_EnipSetAttrSingleReqBuild
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4 通信·协议·数据格式·EtherNet/IP
 * 功能 (Function)       :
 *   组装 CIP 服务 0x10（Set_Attribute_Single）请求：[0x10][EPATH][类型码][数据]。
 *   ① 写服务的数据区由「2 字节类型码 + N 字节值」组成，类型码必须与对端 EDS 的
 *      属性定义一致；本件不猜类型，由调用方显式传入（猜错会得到 0x0003 参数错）；
 *   ② 值按**小端**写入，字节数由 nDataBytes 给定（1/2/4），不足由 payload 高位补 0；
 *   ③ 整报文仍须偶数化，末字节补 0x00——补的是"填充"不是数据，对端按长度丢弃。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 ODVA《CIP Vol 1》第 3-5.5 节
 *                         （Set_Attribute_Single 服务）、第 3-3.4 节（EPATH）、
 *                         第 3-5.3 节（报文偶数长度约定）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 BYTE/DINT
 * 接口约定 (Contract)   : abyBuf 容量 ≥24 字节；nDataBytes ∈ {1,2,4}
 * 轮次 (Round)          : AUTHOR-R142 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN ] nClass     : DINT ｜ 类号 1..65535
// [IN ] nInstance  : DINT ｜ 实例号 1..65535
// [IN ] nAttribute : INT  ｜ 属性号 1..65535
// [IN ] nTypeCode  : INT  ｜ CIP 数据类型码（按 EDS 给，如 0xC4=DINT / 0xCA=REAL）
// [IN ] diValue    : DINT ｜ 待写值（有符号按二进制补码原样送，不做饱和）
// [IN ] nDataBytes : INT  ｜ 值字节数 1/2/4
// [IN_OUT] abyBuf  : ARRAY[0..23] OF BYTE ｜ 输出报文缓冲
// [OUT] nLen       : INT  ｜ 报文总字节数（偶数）
// [OUT] bBad       : BOOL ｜ 入参越界
// [RET] 成功       : BOOL
// 计算口径 / formula: total = 1 + path + 2(type) + nDataBytes + pad(even)
// 调用示例 / usage:
//   // 写 Assembly 实例 1 的 attribute 3 = 100（DINT）
//   bOk := FC_DL_EnipSetAttrSingleReqBuild(nClass := 16#04, nInstance := 16#01,
//            nAttribute := 3, nTypeCode := 16#C4, diValue := 100, nDataBytes := 4,
//            abyBuf := aBuf, nLen => nL, bBad => bB);
//   // → 10 20 04 24 01 30 03 C4 64 00 00 00
// 扫描周期 / scan:  每次下发写请求调用一次；无状态，可重入
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_EnipSetAttrSingleReqBuild : BOOL
VAR_INPUT
    nClass     : DINT;    // 类号 / Object class
    nInstance  : DINT;    // 实例号 / Instance
    nAttribute : INT;     // 属性号 / Attribute
    nTypeCode  : INT;     // 类型码 / CIP data type code
    diValue    : DINT;    // 待写值 / Value to write
    nDataBytes : INT;     // 值字节数 / Value width in bytes
END_VAR
VAR_IN_OUT
    abyBuf     : ARRAY[0..23] OF BYTE;   // 输出报文 / Out frame
END_VAR
VAR_OUTPUT
    nLen       : INT;     // 总长度 / Total length
    bBad       : BOOL;    // 入参非法 / Bad input
END_VAR
VAR
    nPos       : INT;
    dwV        : DWORD;
    i          : INT;
END_VAR
VAR CONSTANT
    DL_SVC_SET_ATTR_SINGLE : BYTE := 16#10;
    DL_SEG_CLASS_8         : BYTE := 16#20;
    DL_SEG_CLASS_16        : BYTE := 16#21;
    DL_SEG_INST_8          : BYTE := 16#24;
    DL_SEG_INST_16         : BYTE := 16#25;
    DL_SEG_ATTR_8          : BYTE := 16#30;
    DL_SEG_ATTR_16         : BYTE := 16#31;
    DL_MAX_VAL             : DINT := 65535;
END_VAR

FC_DL_EnipSetAttrSingleReqBuild := FALSE;
nLen := 0; bBad := FALSE;
FOR i := 0 TO 23 DO
    abyBuf[i] := 0;
END_FOR;

// 段 1｜入参校验
IF (nClass < 1) OR (nClass > DL_MAX_VAL) THEN
    bBad := TRUE;
    RETURN;
END_IF;
IF (nInstance < 1) OR (nInstance > DL_MAX_VAL) THEN
    bBad := TRUE;
    RETURN;
END_IF;
IF (nAttribute < 1) OR (nAttribute > DL_MAX_VAL) THEN
    bBad := TRUE;
    RETURN;
END_IF;
IF (nDataBytes <> 1) AND (nDataBytes <> 2) AND (nDataBytes <> 4) THEN
    bBad := TRUE;
    RETURN;
END_IF;
IF (nTypeCode < 0) OR (nTypeCode > 255) THEN
    bBad := TRUE;
    RETURN;
END_IF;

// 段 2｜服务码 + 类段
abyBuf[0] := DL_SVC_SET_ATTR_SINGLE;
nPos := 1;
IF nClass <= 255 THEN
    abyBuf[nPos] := DL_SEG_CLASS_8;
    abyBuf[nPos + 1] := DWORD_TO_BYTE(DINT_TO_DWORD(nClass));
    nPos := nPos + 2;
ELSE
    dwV := DINT_TO_DWORD(nClass);
    abyBuf[nPos] := DL_SEG_CLASS_16;
    abyBuf[nPos + 1] := DWORD_TO_BYTE(dwV);
    abyBuf[nPos + 2] := DWORD_TO_BYTE(SHR(dwV, 8));
    abyBuf[nPos + 3] := 0;
    nPos := nPos + 4;
END_IF;

// 段 3｜实例段
IF nInstance <= 255 THEN
    abyBuf[nPos] := DL_SEG_INST_8;
    abyBuf[nPos + 1] := DWORD_TO_BYTE(DINT_TO_DWORD(nInstance));
    nPos := nPos + 2;
ELSE
    dwV := DINT_TO_DWORD(nInstance);
    abyBuf[nPos] := DL_SEG_INST_16;
    abyBuf[nPos + 1] := DWORD_TO_BYTE(dwV);
    abyBuf[nPos + 2] := DWORD_TO_BYTE(SHR(dwV, 8));
    abyBuf[nPos + 3] := 0;
    nPos := nPos + 4;
END_IF;

// 段 4｜属性段
IF nAttribute <= 255 THEN
    abyBuf[nPos] := DL_SEG_ATTR_8;
    abyBuf[nPos + 1] := DWORD_TO_BYTE(DINT_TO_DWORD(nAttribute));
    nPos := nPos + 2;
ELSE
    dwV := DINT_TO_DWORD(nAttribute);
    abyBuf[nPos] := DL_SEG_ATTR_16;
    abyBuf[nPos + 1] := DWORD_TO_BYTE(dwV);
    abyBuf[nPos + 2] := DWORD_TO_BYTE(SHR(dwV, 8));
    abyBuf[nPos + 3] := 0;
    nPos := nPos + 4;
END_IF;

// 段 5｜类型码（1 字节，高字节必须为 0；CIP 基础类型码均 ≤0xFF）
abyBuf[nPos] := DWORD_TO_BYTE(DINT_TO_DWORD(nTypeCode));
nPos := nPos + 1;

// 段 6｜值，小端按 nDataBytes 截取（不做饱和：饱和会静默改掉工程师设的值）
dwV := DINT_TO_DWORD(diValue);
abyBuf[nPos] := DWORD_TO_BYTE(dwV);
IF nDataBytes >= 2 THEN
    abyBuf[nPos + 1] := DWORD_TO_BYTE(SHR(dwV, 8));
END_IF;
IF nDataBytes >= 4 THEN
    abyBuf[nPos + 2] := DWORD_TO_BYTE(SHR(dwV, 16));
    abyBuf[nPos + 3] := DWORD_TO_BYTE(SHR(dwV, 24));
END_IF;
nPos := nPos + nDataBytes;

// 段 7｜偶数化
IF (nPos MOD 2) <> 0 THEN
    abyBuf[nPos] := 0;
    nPos := nPos + 1;
END_IF;

nLen := nPos;
FC_DL_EnipSetAttrSingleReqBuild := TRUE;
END_FUNCTION
