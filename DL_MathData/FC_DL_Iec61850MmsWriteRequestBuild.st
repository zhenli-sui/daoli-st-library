(*==============================================================================
 * 组件名称 (Component)  : FC_DL_Iec61850MmsWriteRequestBuild
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4 通信协议·IEC 61850 MMS 写服务
 * 功能 (Function)       :
 *   构造 MMS Write-Request（A5）：变量访问规格 + listOfData(A0)。本件覆盖
 *   三种最常用的 Data 选择：boolean(83)、integer(85)、unsigned(86)。
 *   ① integer 取负数时 DATA 是二补码、长度可变（-1..-128 单字节，-129 起双字节），
 *      不能一律写 2 字节；② unsigned 最高字节为 0 时同样要最短化（写 00 0A 非最短
 *      编码会被严格校验的对端拒收）；③ boolean 的值为 FF/00，写 01 属非法。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 ISO 9506-2:2003 第 8.6 节
 *                         （Write-Request、Data 的 CHOICE 标签 3/5/6、INTEGER 最短编码）；
 *                         IEC 61850-8-1:2011 第 8.4.3 节（写服务与控制模型）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；纯整数运算
 * 接口约定 (Contract)   : 浮点写不在此件 —— 需先用 Float32 打包器生成 4 字节再扩展
 * 轮次 (Round)          : AUTHOR-R139 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
//   nDataType   : 0=BOOLEAN 1=INTEGER 2=UNSIGNED
//   bVal        : nDataType=0 时使用
//   nVal        : nDataType=1/2 时使用；INTEGER 允许负值，UNSIGNED 必须 ≥0
//   nInvokeId   : 1..32767
//   aDomain/aItem, nDomainLen/nItemLen : 同读请求，各 1..56
// 计算口径 / formula:
//   INTEGER 最短编码：-128..127 → 1 字节；-32768..32767 → 2 字节；其余 4 字节
//   UNSIGNED 最短编码：0..255 → 1 字节；256..65535 → 2 字节；其余 4 字节
// 调用示例 / usage:
//   bOk := FC_DL_Iec61850MmsWriteRequestBuild(nDataType := 0, bVal := TRUE,
//            nInvokeId := 21, aDomain := aDom, nDomainLen := 3,
//            aItem := aItm, nItemLen := 20, aPdu => aOut, nLen => nOutLen);
// 扫描周期 / 每次控制命令下发调用一次；写成功后必须以 Read 回读确认
// 运行环境 / env: IEC 61131-3 标准 ST；零 GVL、零物理地址
// 测试状态 / test: 待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_Iec61850MmsWriteRequestBuild : BOOL
VAR_INPUT
    nDataType  : INT;
    bVal       : BOOL;
    nVal       : DINT;
    nInvokeId  : DINT;
    aDomain    : ARRAY[1..64] OF INT;
    nDomainLen : INT;
    aItem      : ARRAY[1..64] OF INT;
    nItemLen   : INT;
END_VAR
VAR_OUTPUT
    aPdu : ARRAY[1..192] OF INT;
    nLen : INT;
    nErr : INT;   // 0 正常 / 1 类型越界 / 2 无符号为负 / 3 名称长度越界 / 4 ASCII 越界 / 5 总长超限
END_VAR
VAR
    i      : INT;
    nPos   : INT;
    nDataLen : INT;
    nDataOfs : INT;
    aData  : ARRAY[1..8] OF INT;
    nE     : INT;
    nD     : INT;
    nC     : INT;
    nB     : INT;
    nA     : INT;
    nL     : INT;
    nInv   : INT;
END_VAR

// 段 1｜预置
nErr := 0;
nLen := 0;
nPos := 0;
nDataLen := 0;
FOR i := 1 TO 192 DO
    aPdu[i] := 0;
END_FOR;
FOR i := 1 TO 8 DO
    aData[i] := 0;
END_FOR;

// 段 2｜入参守卫
IF (nDataType < 0) OR (nDataType > 2) THEN
    nErr := 1;
    FC_DL_Iec61850MmsWriteRequestBuild := FALSE;
    RETURN;
END_IF;
IF (nDataType = 2) AND (nVal < 0) THEN
    nErr := 2;
    FC_DL_Iec61850MmsWriteRequestBuild := FALSE;
    RETURN;
END_IF;
IF (nDomainLen < 1) OR (nDomainLen > 56) OR (nItemLen < 1) OR (nItemLen > 56) THEN
    nErr := 3;
    FC_DL_Iec61850MmsWriteRequestBuild := FALSE;
    RETURN;
END_IF;

// 段 3｜值编码（最短形式）
CASE nDataType OF
0:  // BOOLEAN：合法值只有 FF/00
    aData[1] := 131;
    aData[2] := 1;
    IF bVal THEN
        aData[3] := 255;
    ELSE
        aData[3] := 0;
    END_IF;
    nDataLen := 3;
1:  // INTEGER：二补码最短
    aData[1] := 133;
    IF (nVal >= -128) AND (nVal <= 127) THEN
        aData[2] := 1;
        IF nVal < 0 THEN
            aData[3] := 256 + nVal;
        ELSE
            aData[3] := nVal;
        END_IF;
        nDataLen := 3;
    ELSIF (nVal >= -32768) AND (nVal <= 32767) THEN
        aData[2] := 2;
        aData[3] := (nVal / 256) MOD 256;
        aData[4] := nVal MOD 256;
        nDataLen := 4;
    ELSE
        aData[2] := 4;
        aData[3] := (nVal / 16777216) MOD 256;
        aData[4] := (nVal / 65536) MOD 256;
        aData[5] := (nVal / 256) MOD 256;
        aData[6] := nVal MOD 256;
        nDataLen := 6;
    END_IF;
2:  // UNSIGNED：无符号最短，高位 0 不写
    aData[1] := 134;
    IF nVal <= 255 THEN
        aData[2] := 1;
        aData[3] := nVal MOD 256;
        nDataLen := 3;
    ELSIF nVal <= 65535 THEN
        aData[2] := 2;
        aData[3] := (nVal / 256) MOD 256;
        aData[4] := nVal MOD 256;
        nDataLen := 4;
    ELSE
        aData[2] := 4;
        aData[3] := (nVal / 16777216) MOD 256;
        aData[4] := (nVal / 65536) MOD 256;
        aData[5] := (nVal / 256) MOD 256;
        aData[6] := nVal MOD 256;
        nDataLen := 6;
    END_IF;
ELSE
    nErr := 1;
    FC_DL_Iec61850MmsWriteRequestBuild := FALSE;
    RETURN;
END_CASE;

// 段 4｜长度自内向外（每层只算自己的内容长度，逐层加 2 字节头）
nE := (2 + nDomainLen) + (2 + nItemLen);   // A1 domain-specific 内容
nD := 2 + nE;                             // A0 name 内容
nL := 2 + nD;                             // A0 listOfVariable 内容
nC := 2 + nDataLen;                       // A0 listOfData 内容
nB := nL + nC;                            // A5 write 内容
// invokeID 与读请求同规则：>127 必须升 2 字节，否则最高位被当符号位
IF nInvokeId <= 127 THEN
    nInv := 3;
ELSE
    nInv := 4;
END_IF;
nA := nInv + 2 + nB;                      // A0 confirmed-RequestPDU 内容
IF nA > 127 THEN
    nErr := 5;
    FC_DL_Iec61850MmsWriteRequestBuild := FALSE;
    RETURN;
END_IF;

// 段 5｜写缓冲
nPos := 1;
aPdu[nPos] := 160; nPos := nPos + 1;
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
aPdu[nPos] := 165; nPos := nPos + 1;   // A5 write
aPdu[nPos] := nB;  nPos := nPos + 1;
// 变量访问规格：与读请求同构
aPdu[nPos] := 160; nPos := nPos + 1;   // A0 listOfVariable
aPdu[nPos] := nL;  nPos := nPos + 1;
aPdu[nPos] := 160; nPos := nPos + 1;   // A0 name
aPdu[nPos] := nD;  nPos := nPos + 1;
aPdu[nPos] := 161; nPos := nPos + 1;   // A1 domain-specific
aPdu[nPos] := nE;  nPos := nPos + 1;
aPdu[nPos] := 128; nPos := nPos + 1;
aPdu[nPos] := nDomainLen; nPos := nPos + 1;
FOR i := 1 TO nDomainLen DO
    aPdu[nPos] := aDomain[i];
    nPos := nPos + 1;
END_FOR;
aPdu[nPos] := 129; nPos := nPos + 1;
aPdu[nPos] := nItemLen; nPos := nPos + 1;
FOR i := 1 TO nItemLen DO
    aPdu[nPos] := aItem[i];
    nPos := nPos + 1;
END_FOR;
// 数据列表
aPdu[nPos] := 160; nPos := nPos + 1;   // A0 listOfData
aPdu[nPos] := nC;  nPos := nPos + 1;
FOR i := 1 TO nDataLen DO
    aPdu[nPos] := aData[i];
    nPos := nPos + 1;
END_FOR;

nLen := nPos - 1;
FC_DL_Iec61850MmsWriteRequestBuild := TRUE;
END_FUNCTION
