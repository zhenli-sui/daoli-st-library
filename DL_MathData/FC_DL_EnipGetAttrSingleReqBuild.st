(*==============================================================================
 * 组件名称 (Component)  : FC_DL_EnipGetAttrSingleReqBuild
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4 通信·协议·数据格式·EtherNet/IP
 * 功能 (Function)       :
 *   组装 CIP 服务 0x0E（Get_Attribute_Single）的完整请求报文：
 *   [0x0E][EPATH: 类段][EPATH: 实例段][EPATH: 属性段]。
 *   ① 三段各自独立选择 8 位或 16 位形态——**逐段判定**，不能"一个宽全宽"：
 *      类号通常 ≤255 用 8 位，实例号常 >255 用 16 位，属性号多 ≤255 用 8 位；
 *   ② 16 位形态必须补 1 字节使该段总长为偶数（段头 2 字节 + 值 2 字节 = 4），
 *      漏补会让后续段整体错位 1 字节，对端读出的属性号变成实例号高位，极难定位；
 *   ③ 报文总长必须是偶数，末段补位由本件统一处理，调用方不要再补。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 ODVA《The CIP Networks
 *                         Library Vol 1 (Common Industrial Protocol)》第 3-5.5 节
 *                         （服务码分配）、第 3-3.4 节（EPATH 逻辑段编码）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 BYTE/DINT
 * 接口约定 (Contract)   : abyBuf 容量 ≥14 字节；nClass/nInstance/nAttribute ≥1
 * 轮次 (Round)          : AUTHOR-R142 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN ] nClass     : DINT ｜ 目标对象类号（1..65535，常见 0x01 Identity / 0x04 Assembly）
// [IN ] nInstance  : DINT ｜ 实例号（1..65535）
// [IN ] nAttribute : INT  ｜ 属性号（1..65535，0 表示类级属性，本件不接受 0）
// [IN_OUT] abyBuf  : ARRAY[0..15] OF BYTE ｜ 输出报文缓冲
// [OUT] nLen       : INT  ｜ 报文总字节数（偶数）
// [OUT] nPathLen   : INT  ｜ EPATH 字节数（不含服务码）
// [OUT] bBad       : BOOL ｜ 入参越界 / 路径超缓冲
// [RET] 成功       : BOOL
// 计算口径 / formula: total = 1 + Σ(段长)；8 位段=2 字节，16 位段=4 字节（含补位）
// 调用示例 / usage:
//   bOk := FC_DL_EnipGetAttrSingleReqBuild(nClass := 16#04, nInstance := 16#01,
//            nAttribute := 3, abyBuf := aBuf, nLen => nL, nPathLen => nP, bBad => bB);
//   // → 0E 20 04 24 01 30 03（7 字节，末段后补 1 字节 0x00 使总长 8）
// 扫描周期 / scan:  每发一次请求调用一次；无状态，可重入
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_EnipGetAttrSingleReqBuild : BOOL
VAR_INPUT
    nClass     : DINT;    // 类号 / Object class
    nInstance  : DINT;    // 实例号 / Instance
    nAttribute : INT;     // 属性号 / Attribute
END_VAR
VAR_IN_OUT
    abyBuf     : ARRAY[0..15] OF BYTE;   // 输出报文 / Out frame
END_VAR
VAR_OUTPUT
    nLen       : INT;     // 总长度 / Total length
    nPathLen   : INT;     // 路径长度 / EPATH length
    bBad       : BOOL;    // 入参非法 / Bad input
END_VAR
VAR
    nPos       : INT;     // 写游标 / write cursor
    dwV        : DWORD;   // 值无符号化 / value as DWORD
    i          : INT;     // 清缓冲用 / clear index
END_VAR
VAR CONSTANT
    DL_SVC_GET_ATTR_SINGLE : BYTE := 16#0E;   // 服务码 / Service code
    DL_SEG_CLASS_8         : BYTE := 16#20;   // 类 8 位 / Class, 8-bit
    DL_SEG_CLASS_16        : BYTE := 16#21;   // 类 16 位 / Class, 16-bit
    DL_SEG_INST_8          : BYTE := 16#24;   // 实例 8 位 / Instance, 8-bit
    DL_SEG_INST_16         : BYTE := 16#25;   // 实例 16 位 / Instance, 16-bit
    DL_SEG_ATTR_8          : BYTE := 16#30;   // 属性 8 位 / Attribute, 8-bit
    DL_SEG_ATTR_16         : BYTE := 16#31;   // 属性 16 位 / Attribute, 16-bit
    DL_MAX_VAL             : DINT := 65535;   // 段值上限 / Segment max
END_VAR

FC_DL_EnipGetAttrSingleReqBuild := FALSE;
nLen := 0; nPathLen := 0; bBad := FALSE;
FOR i := 0 TO 15 DO
    abyBuf[i] := 0;
END_FOR;

// 段 1｜入参校验：三类号都必须 ≥1 且 ≤65535（0 属保留值，不留"全 0 请求"这种哑弹）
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

// 段 2｜服务码
abyBuf[0] := DL_SVC_GET_ATTR_SINGLE;
nPos := 1;

// 段 3｜类段
IF nClass <= 255 THEN
    abyBuf[nPos] := DL_SEG_CLASS_8;
    abyBuf[nPos + 1] := DWORD_TO_BYTE(DINT_TO_DWORD(nClass));
    nPos := nPos + 2;
ELSE
    dwV := DINT_TO_DWORD(nClass);
    abyBuf[nPos] := DL_SEG_CLASS_16;
    abyBuf[nPos + 1] := DWORD_TO_BYTE(dwV);
    abyBuf[nPos + 2] := DWORD_TO_BYTE(SHR(dwV, 8));
    abyBuf[nPos + 3] := 0;                     // 16 位段补位 / pad to even
    nPos := nPos + 4;
END_IF;

// 段 4｜实例段（独立判宽，与类段宽度无关）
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

// 段 5｜属性段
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

// 段 6｜整体偶数化：CIP 报文总长必须为偶数，奇数补 1 字节 0x00
IF (nPos MOD 2) <> 0 THEN
    abyBuf[nPos] := 0;
    nPos := nPos + 1;
END_IF;

nPathLen := nPos - 1;      // 不含服务码 / exclude service byte
nLen := nPos;
FC_DL_EnipGetAttrSingleReqBuild := TRUE;
END_FUNCTION
