(*==============================================================================
 * 组件名称 (Component)  : FC_DL_Iec61850MmsObjectNameDecode
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4 通信协议·IEC 61850 MMS 对象名
 * 功能 (Function)       :
 *   解析 MMS ObjectName 的 CHOICE：vmd-specific(80) / domain-specific(A1) /
 *   aa-specific(A2)，给出域名与项名在缓冲中的**偏移与长度**（不复制字符串，
 *   避免在 PLC 里做字符串拼接）。三个 choice 用同一个标签字节空间，
 *   全靠首个标签区分；把 A1 当 vmd 解析会把长度字节当名字首字符。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 ISO 9506-2:2003 第 8.3 节
 *                         （ObjectName 与 ObjectClass 的 CHOICE 编码）；
 *                         IEC 61850-8-1:2011 第 8.4.2 节（域名/项名各 ≤64 字节）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；纯整数运算
 * 接口约定 (Contract)   : 输出偏移为 1 基缓冲下标，长度 0 表示该段不存在
 * 轮次 (Round)          : AUTHOR-R139 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
//   aBuf[1..256] : 报文缓冲
//   nStart       : ObjectName 首字节下标（1 基）
//   nAvail       : 可用字节数
// 输出：
//   nKind   : 1=vmd-specific 2=domain-specific 3=aa-specific
//   nDomOfs/nDomLen   : 域名（vmd 形式下为对象名本体）
//   nItemOfs/nItemLen : 项名（仅 domain-specific 有意义）
//   nErr : 0 正常 / 1 越界 / 2 未知标签 / 3 子标签缺失 / 4 名字长度非法 / 5 字符非可打印 ASCII
// 计算口径 / formula:
//   A1 内容 = 80 <len> <bytes> 81 <len> <bytes>（IMPLICIT 标识符，无内层 0x13 标签）
//   A2 内容 = 三个同构标识符（aarq / aare / 保留），本件只取前两段
// 调用示例 / usage:
//   bOk := FC_DL_Iec61850MmsObjectNameDecode(aBuf := aRx, nStart := 9,
//            nAvail := nRxLen - 8, nKind => nK, nDomOfs => nDO, nDomLen => nDL,
//            nItemOfs => nIO, nItemLen => nIL, nErr => nE);
// 扫描周期 / 每个变量规格调用一次；纯函数无状态
// 运行环境 / env: IEC 61131-3 标准 ST；零 GVL、零物理地址
// 测试状态 / test: 待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_Iec61850MmsObjectNameDecode : BOOL
VAR_INPUT
    aBuf   : ARRAY[1..256] OF INT;
    nStart : INT;
    nAvail : INT;
END_VAR
VAR_OUTPUT
    nKind     : INT;
    nDomOfs   : INT;
    nDomLen   : INT;
    nItemOfs  : INT;
    nItemLen  : INT;
    nErr      : INT;
END_VAR
VAR
    i       : INT;
    nPos    : INT;
    nEnd    : INT;
    nTag    : INT;
    nLen    : INT;
    nCnt    : INT;
    aSegOfs : ARRAY[1..3] OF INT;
    aSegLen : ARRAY[1..3] OF INT;
END_VAR

// 段 1｜预置
nKind := 0;
nDomOfs := 0;
nDomLen := 0;
nItemOfs := 0;
nItemLen := 0;
nErr := 0;
FOR i := 1 TO 3 DO
    aSegOfs[i] := 0;
    aSegLen[i] := 0;
END_FOR;

// 段 2｜入参守卫
IF (nStart < 1) OR (nAvail < 2) OR ((nStart + nAvail - 1) > 256) THEN
    nErr := 1;
    FC_DL_Iec61850MmsObjectNameDecode := FALSE;
    RETURN;
END_IF;
nEnd := nStart + nAvail - 1;
nTag := aBuf[nStart];
nLen := aBuf[nStart + 1];

// 段 3｜按 choice 分派，逐段取标识符
nPos := nStart + 2;
IF nTag = 128 THEN
    // vmd-specific：内容即名字本体（IMPLICIT 已吃掉 0x13 标签）
    nKind := 1;
    nCnt := 1;
    aSegOfs[1] := nPos;
    aSegLen[1] := nLen;
ELSIF (nTag = 161) OR (nTag = 162) THEN
    nKind := 2;
    IF nTag = 162 THEN
        nKind := 3;
    END_IF;
    nCnt := 2;
    IF (nCnt = 2) AND (nLen > 0) THEN
        FOR i := 1 TO 2 DO
            IF (nPos + 1) > nEnd THEN
                nErr := 3;
                FC_DL_Iec61850MmsObjectNameDecode := FALSE;
                RETURN;
            END_IF;
            aSegOfs[i] := nPos + 2;
            aSegLen[i] := aBuf[nPos + 1];
            nPos := nPos + 2 + aSegLen[i];
        END_FOR;
    END_IF;
ELSE
    nErr := 2;
    FC_DL_Iec61850MmsObjectNameDecode := FALSE;
    RETURN;
END_IF;

// 段 4｜标识符合法性与字符集
FOR i := 1 TO nCnt DO
    IF (aSegLen[i] < 1) OR (aSegLen[i] > 64) THEN
        nErr := 4;
        FC_DL_Iec61850MmsObjectNameDecode := FALSE;
        RETURN;
    END_IF;
    IF (aSegOfs[i] + aSegLen[i] - 1) > nEnd THEN
        nErr := 3;
        FC_DL_Iec61850MmsObjectNameDecode := FALSE;
        RETURN;
    END_IF;
END_FOR;
FOR i := aSegOfs[1] TO (aSegOfs[1] + aSegLen[1] - 1) DO
    IF (aBuf[i] < 32) OR (aBuf[i] > 127) THEN
        nErr := 5;
        FC_DL_Iec61850MmsObjectNameDecode := FALSE;
        RETURN;
    END_IF;
END_FOR;

// 段 5｜输出定位
nDomOfs := aSegOfs[1];
nDomLen := aSegLen[1];
IF nCnt > 1 THEN
    nItemOfs := aSegOfs[2];
    nItemLen := aSegLen[2];
    FOR i := nItemOfs TO (nItemOfs + nItemLen - 1) DO
        IF (aBuf[i] < 32) OR (aBuf[i] > 127) THEN
            nErr := 5;
            FC_DL_Iec61850MmsObjectNameDecode := FALSE;
            RETURN;
        END_IF;
    END_FOR;
END_IF;
FC_DL_Iec61850MmsObjectNameDecode := TRUE;
END_FUNCTION
