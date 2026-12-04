(*==============================================================================
 * 组件名称 (Component)  : FC_DL_Iec61850MmsInitiatePduBuild
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4 通信协议·IEC 61850 MMS 会话建立
 * 功能 (Function)       :
 *   构造 MMS Initiate-RequestPDU（标签 A8）：把本端可接收的最大 MMS PDU 长度、
 *   两端在途服务上限、嵌套层数与 85 位 servicesSupported 位串编成字节流。
 *   三个坑必须在这里挡住：① localDetail 的高字节为 0 时必须补 0x00 前导
 *   （65000=0xFDE8 的最高位为 1，不补会被解成负数）；② 各字段标签是上下文
 *   类别、隐式 INTEGER，不带 0x02 通用标签；③ servicesSupported 是位串，
 *   首字节是“未用位数”，不是数据。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 ISO 9506-2:2003 第 8.1 节
 *                         （Initiate-RequestPDU 与 ServiceSupport 位串）；
 *                         IEC 61850-8-1:2011 第 8.4 节（MMS 映射与 65000 上限）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；纯整数运算
 * 接口约定 (Contract)   : aSvcSupported 为 11 字节位串本体（不含未用位数首字节）
 * 轮次 (Round)          : AUTHOR-R139 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
//   nLocalDetail    : 本端可收最大 MMS PDU 字节数，常用 65000，范围 1..65535
//   nMaxOutCalling  : 主叫侧在途服务上限 1..32767（0 非法，栈会挂死）
//   nMaxOutCalled   : 被叫侧在途服务上限 1..32767
//   nNestingLevel   : 数据结构嵌套层数 1..16，61850 只用 4
//   aSvcSupported   : 11 字节能力位串（bit0 read / bit1 write / bit3 getNameList …）
// 计算口径 / formula:
//   总长 = 2 + L(A8 内容)；内容 = 80 03 02 hi lo + 81 01 x + 82 01 y + 83 01 z + 84 0C 00 b1..b11
// 调用示例 / usage:
//   bOk := FC_DL_Iec61850MmsInitiatePduBuild(nLocalDetail := 65000,
//            nMaxOutCalling := 5, nMaxOutCalled := 5, nNestingLevel := 4,
//            aSvcSupported := aSvc, aPdu => aOut, nLen => nOutLen);
// 扫描周期 / 仅在建立关联时调用一次，非周期件
// 运行环境 / env: IEC 61131-3 标准 ST；零 GVL、零物理地址
// 测试状态 / test: 待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_Iec61850MmsInitiatePduBuild : BOOL
VAR_INPUT
    nLocalDetail   : DINT;
    nMaxOutCalling : INT;
    nMaxOutCalled  : INT;
    nNestingLevel  : INT;
    aSvcSupported  : ARRAY[1..11] OF INT;
END_VAR
VAR_OUTPUT
    aPdu : ARRAY[1..32] OF INT;
    nLen : INT;
    nErr : INT;    // 0 正常 / 1 localDetail 越界 / 2 在途上限非法 / 3 层数越界 / 4 位串越界
END_VAR
VAR
    i    : INT;
    nPos : INT;
    nHi  : INT;
    nLo  : INT;
    nGap : INT;
END_VAR

// 段 1｜预置
nErr := 0;
nLen := 0;
nPos := 0;
FOR i := 1 TO 32 DO
    aPdu[i] := 0;
END_FOR;

// 段 2｜入参守卫
IF (nLocalDetail < 1) OR (nLocalDetail > 65535) THEN
    nErr := 1;
    FC_DL_Iec61850MmsInitiatePduBuild := FALSE;
    RETURN;
END_IF;
IF (nMaxOutCalling < 1) OR (nMaxOutCalling > 32767) OR
   (nMaxOutCalled < 1) OR (nMaxOutCalled > 32767) THEN
    nErr := 2;
    FC_DL_Iec61850MmsInitiatePduBuild := FALSE;
    RETURN;
END_IF;
IF (nNestingLevel < 1) OR (nNestingLevel > 16) THEN
    nErr := 3;
    FC_DL_Iec61850MmsInitiatePduBuild := FALSE;
    RETURN;
END_IF;
FOR i := 1 TO 11 DO
    IF (aSvcSupported[i] < 0) OR (aSvcSupported[i] > 255) THEN
        nErr := 4;
        FC_DL_Iec61850MmsInitiatePduBuild := FALSE;
        RETURN;
    END_IF;
END_FOR;

// 段 3｜拆 localDetail 并判定是否需要补前导 0
//   注意 nGap 记的是 INTEGER 的“内容字节数”（02 之后），不是整个字段字节数：
//   无前导 0 → 02 hi lo（2）；最高位为 1 → 02 00 hi lo（3）。整段还要再加标签与长度各 1。
nHi := nLocalDetail / 256;
nLo := nLocalDetail MOD 256;
IF nHi >= 128 THEN
    nGap := 3;      // 02 00 hi lo —— 补前导 0 防符号位
ELSE
    nGap := 2;      // 02 hi lo
END_IF;

// 段 4｜逐段写入
nPos := 1;
aPdu[nPos] := 168;                 // A8 : initiate-RequestPDU
nPos := nPos + 1;
// 内容 = [0]localDetail(2+nGap) + [1](3) + [2](3) + [3](3) + [4]位串(14)
aPdu[nPos] := (2 + nGap) + 3 + 3 + 3 + 14;
nPos := nPos + 1;
aPdu[nPos] := 128;                 // [0] localDetailCalling
nPos := nPos + 1;
aPdu[nPos] := nGap + 1;            // 该 TLV 内容 = 02 + nGap 字节
nPos := nPos + 1;
aPdu[nPos] := 2;                   // INTEGER
nPos := nPos + 1;
IF nGap = 3 THEN
    aPdu[nPos] := 0;
    nPos := nPos + 1;
END_IF;
aPdu[nPos] := nHi;
nPos := nPos + 1;
aPdu[nPos] := nLo;
nPos := nPos + 1;
aPdu[nPos] := 129;                 // [1] proposedMaxServOutstandingCalling
nPos := nPos + 1;
aPdu[nPos] := 1;
nPos := nPos + 1;
aPdu[nPos] := nMaxOutCalling;
nPos := nPos + 1;
aPdu[nPos] := 130;                 // [2] proposedMaxServOutstandingCalled
nPos := nPos + 1;
aPdu[nPos] := 1;
nPos := nPos + 1;
aPdu[nPos] := nMaxOutCalled;
nPos := nPos + 1;
aPdu[nPos] := 131;                 // [3] proposedDataStructureNestingLevel
nPos := nPos + 1;
aPdu[nPos] := 1;
nPos := nPos + 1;
aPdu[nPos] := nNestingLevel;
nPos := nPos + 1;
aPdu[nPos] := 132;                 // [4] mmsInitiateServiceSupport
nPos := nPos + 1;
aPdu[nPos] := 12;                  // 位串：1 字节未用位数 + 11 字节本体
nPos := nPos + 1;
aPdu[nPos] := 0;                   // 85 位恰好用满 11 字节，未用位数 = 0
nPos := nPos + 1;
FOR i := 1 TO 11 DO
    aPdu[nPos] := aSvcSupported[i];
    nPos := nPos + 1;
END_FOR;

nLen := nPos - 1;
FC_DL_Iec61850MmsInitiatePduBuild := TRUE;
END_FUNCTION
