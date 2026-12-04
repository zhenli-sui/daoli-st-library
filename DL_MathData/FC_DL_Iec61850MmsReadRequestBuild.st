(*==============================================================================
 * 组件名称 (Component)  : FC_DL_Iec61850MmsReadRequestBuild
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4 通信协议·IEC 61850 MMS 读服务
 * 功能 (Function)       :
 *   构造一条 MMS Read-Request：confirmed-RequestPDU(A0) → invokeID → read(A4)
 *   → listOfVariable(A0) → VariableSpecification.name(A0) → domain-specific
 *   ObjectName(A1) → domainId(80) + itemId(81)。
 *   五层标签全部是上下文类别，同名标签（A0）在不同层出现三次很容易错位，
 *   因此本件按“内层先算长度、外层再套”的顺序一次成型，不做回填。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 ISO 9506-2:2003 第 8.4/8.5 节
 *                         （Confirmed-RequestPDU、Read-Request、VariableAccess-
 *                         Specification、ObjectName 的 CHOICE 标签编号）；
 *                         IEC 61850-8-1:2011 第 8.4.2 节（域特定对象名 ≤64 字符）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；纯整数运算
 * 接口约定 (Contract)   : 域/项名按 ASCII 字节给出；两者均 1..56 字节（见边界说明）
 * 轮次 (Round)          : AUTHOR-R139 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
//   nInvokeId   : 1..2147483647，按关联内单调递增；回包用它配对
//   aDomain     : 逻辑设备域名，如 "LD0"、"TEMPLATE"（ASCII 字节）
//   nDomainLen  : 1..56
//   aItem       : 数据对象引用，如 "GGIO1$ST$Ind1$stVal"
//   nItemLen    : 1..56
// 计算口径 / formula（e/d/c/b/a 为各层内容长度，全部按单字节短式写出）:
//   e = 2+nDomainLen + 2+nItemLen          ← A1 内容
//   d = 2+e ；c = 2+d ；b = 2+c ；a = 3 + 2+b
//   总长 = 2 + a；要求 a ≤ 127，否则 nErr=5（超长请改用长式长度扩展版）
// 调用示例 / usage:
//   bOk := FC_DL_Iec61850MmsReadRequestBuild(nInvokeId := 17,
//            aDomain := aDom, nDomainLen := 3, aItem := aItm, nItemLen := 18,
//            aPdu => aOut, nLen => nOutLen);
// 扫描周期 / 每次读请求调用一次；同帧内多变量时应循环调用并复用一个 invokeID 池
// 运行环境 / env: IEC 61131-3 标准 ST；零 GVL、零物理地址
// 测试状态 / test: 待执行（仅过静态编译闸）
// 已知边界 / limit: 域/项名各 >56 字节时 a 会越过 127，本件拒绝而不静默截断
// ---------------------------------------------------------------------------
FUNCTION FC_DL_Iec61850MmsReadRequestBuild : BOOL
VAR_INPUT
    nInvokeId  : DINT;
    aDomain    : ARRAY[1..64] OF INT;
    nDomainLen : INT;
    aItem      : ARRAY[1..64] OF INT;
    nItemLen   : INT;
END_VAR
VAR_OUTPUT
    aPdu : ARRAY[1..192] OF INT;
    nLen : INT;
    nErr : INT;   // 0 正常 / 1 invokeId 越界 / 2 域名长度越界 / 3 项名长度越界 / 4 字节越界 / 5 总长超短式
END_VAR
VAR
    i    : INT;
    nPos : INT;
    nE   : INT;
    nInv : INT;
    nD   : INT;
    nC   : INT;
    nB   : INT;
    nA   : INT;
END_VAR

// 段 1｜预置
nErr := 0;
nLen := 0;
nPos := 0;
FOR i := 1 TO 192 DO
    aPdu[i] := 0;
END_FOR;

// 段 2｜入参守卫
IF (nInvokeId < 1) OR (nInvokeId > 2147483647) THEN
    nErr := 1;
    FC_DL_Iec61850MmsReadRequestBuild := FALSE;
    RETURN;
END_IF;
IF (nDomainLen < 1) OR (nDomainLen > 56) THEN
    nErr := 2;
    FC_DL_Iec61850MmsReadRequestBuild := FALSE;
    RETURN;
END_IF;
IF (nItemLen < 1) OR (nItemLen > 56) THEN
    nErr := 3;
    FC_DL_Iec61850MmsReadRequestBuild := FALSE;
    RETURN;
END_IF;
FOR i := 1 TO 64 DO
    IF ((i <= nDomainLen) AND ((aDomain[i] < 1) OR (aDomain[i] > 127))) OR
       ((i <= nItemLen) AND ((aItem[i] < 1) OR (aItem[i] > 127))) THEN
        nErr := 4;      // VisibleString 只允许可打印 ASCII
        FC_DL_Iec61850MmsReadRequestBuild := FALSE;
        RETURN;
    END_IF;
END_FOR;

// 段 3｜由内向外算长度
nE := (2 + nDomainLen) + (2 + nItemLen);
nD := 2 + nE;
nC := 2 + nD;
nB := 2 + nC;
// invokeID 是 INTEGER：>127 时最高位为 1，必须升为 2 字节，否则对端读成负数
IF nInvokeId <= 127 THEN
    nInv := 3;          // 02 01 xx
ELSE
    nInv := 4;          // 02 02 hi lo
END_IF;
nA := nInv + 2 + nB;
IF nA > 127 THEN
    nErr := 5;
    FC_DL_Iec61850MmsReadRequestBuild := FALSE;
    RETURN;
END_IF;

// 段 4｜由外向内写（顺序直观，长度已算定，无回填）
nPos := 1;
aPdu[nPos] := 160; nPos := nPos + 1;   // A0 confirmed-RequestPDU
aPdu[nPos] := nA;  nPos := nPos + 1;
aPdu[nPos] := 2;   nPos := nPos + 1;   // INTEGER
IF nInvokeId <= 127 THEN
    aPdu[nPos] := 1; nPos := nPos + 1;
    aPdu[nPos] := nInvokeId; nPos := nPos + 1;
ELSE
    aPdu[nPos] := 2; nPos := nPos + 1;
    aPdu[nPos] := nInvokeId / 256; nPos := nPos + 1;
    aPdu[nPos] := nInvokeId MOD 256; nPos := nPos + 1;
END_IF;
aPdu[nPos] := 164; nPos := nPos + 1;   // A4 read
aPdu[nPos] := nB;  nPos := nPos + 1;
aPdu[nPos] := 160; nPos := nPos + 1;   // A0 listOfVariable
aPdu[nPos] := nC;  nPos := nPos + 1;
aPdu[nPos] := 160; nPos := nPos + 1;   // A0 VariableSpecification.name
aPdu[nPos] := nD;  nPos := nPos + 1;
aPdu[nPos] := 161; nPos := nPos + 1;   // A1 domain-specific ObjectName
aPdu[nPos] := nE;  nPos := nPos + 1;
aPdu[nPos] := 128; nPos := nPos + 1;   // 80 domainId
aPdu[nPos] := nDomainLen; nPos := nPos + 1;
FOR i := 1 TO nDomainLen DO
    aPdu[nPos] := aDomain[i];
    nPos := nPos + 1;
END_FOR;
aPdu[nPos] := 129; nPos := nPos + 1;   // 81 itemId
aPdu[nPos] := nItemLen; nPos := nPos + 1;
FOR i := 1 TO nItemLen DO
    aPdu[nPos] := aItem[i];
    nPos := nPos + 1;
END_FOR;

nLen := nPos - 1;
FC_DL_Iec61850MmsReadRequestBuild := TRUE;
END_FUNCTION
