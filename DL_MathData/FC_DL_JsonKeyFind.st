(*==============================================================================
 * 组件名称 (Component)  : FC_DL_JsonKeyFind
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_MathData
 * 功能 (Function)       : 平铺 JSON 文本中定位某个键的值区间。只支持「对象 + 标量值」
 *                         子集（不做嵌套、不做数组遍历），足以覆盖 MES/上位机下发的
 *                         配方、工单、心跳报文。返回值的起止下标与「是否字符串」标志，
 *                         便于调用方分别走数字解析或转义还原。
 *                         注意：不做完整语法校验——设备侧 JSON 常被人工补丁改坏，
 *                         要求全量校验会因一个尾逗号拒收整条工单，得不偿失。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 RFC 8259 (JSON) 第 4/7 节词法与
 *                         字符串文法独立实现；未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500 直接可用；
 *                         只用 BYTE 数组与 INT 下标，无动态内存。
 * 接口约定 (Contract)   : 键名区分大小写；只取首个命中（重复键视为配置错误，置 bDupKey）。
 *                         字符串值返回引号之间的区间（不含引号）；数字/布尔返回裸文本区间。
 *                         未命中返回 FALSE 且 nValStart = -1。
 * 轮次 (Round)          : AUTHOR-R124 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] aBuf     : ARRAY[0..255] OF BYTE ｜ JSON 文本缓冲
// [IN   ] nLen     : INT ｜ 有效长度
// [IN   ] aKey     : ARRAY[0..31] OF BYTE ｜ 待查键名（不含引号）
// [IN   ] nKeyLen  : INT ｜ 键名长度 1..32
// [OUT  ] nValStart: INT ｜ 值起始下标（含首字符）
// [OUT  ] nValEnd  : INT ｜ 值结束下标（闭区间）
// [OUT  ] bIsString: BOOL ｜ 值被引号包裹
// [OUT  ] bDupKey  : BOOL ｜ 同一键出现多次
// [RET  ] 是否命中 : BOOL
// 计算口径 / formula: 逐位置比对 '"' + key + '"' + 空白* + ':' + 空白*，再按值类型定界
// 调用示例 / usage: bOk := FC_DL_JsonKeyFind(aBuf := aRx, nLen := nRx, aKey := aK,
//   nKeyLen := 4, nValStart => nS, nValEnd => nE, bIsString => bStr);
// 扫描周期 / scan:  FUNCTION 无状态；整帧收齐后调用一次
// 运行环境 / env:   IEC 61131-3 标准 ST；CODESYS / TwinCAT / 汇川 / S7-1500 移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本件仅通过静态编译闸，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_JsonKeyFind : BOOL
VAR_INPUT
    aBuf    : ARRAY[0..255] OF BYTE;
    nLen    : INT;
    aKey    : ARRAY[0..31] OF BYTE;
    nKeyLen : INT;
END_VAR
VAR_OUTPUT
    nValStart : INT;
    nValEnd   : INT;
    bIsString : BOOL;
    bDupKey   : BOOL;
END_VAR
VAR
    i     : INT;
    j     : INT;
    nCh   : DINT;
    bHit  : BOOL;
    bOk   : BOOL;
    nStart: INT;
    nEnd  : INT;
    bFound: BOOL;
    bStr  : BOOL;
    bClosed : BOOL;
END_VAR

FC_DL_JsonKeyFind := FALSE;
nValStart := -1;
nValEnd := -1;
bIsString := FALSE;
bDupKey := FALSE;
bFound := FALSE;
bStr := FALSE;
nStart := -1;
nEnd := -1;

IF (nLen <= 0) OR (nLen > 256) OR (nKeyLen <= 0) OR (nKeyLen > 32) THEN
    RETURN;
END_IF;

i := 0;
WHILE i <= nLen - 1 DO
    nCh := BYTE_TO_DINT(aBuf[i]);
    bHit := FALSE;

    IF nCh = 34 THEN                           (* 可能的键起始引号 *)
        bOk := TRUE;
        IF (i + nKeyLen + 1) <= (nLen - 1) THEN
            FOR j := 0 TO nKeyLen - 1 DO
                IF BYTE_TO_DINT(aBuf[i + 1 + j]) <> BYTE_TO_DINT(aKey[j]) THEN
                    bOk := FALSE;
                END_IF;
            END_FOR;
            IF bOk THEN
                IF BYTE_TO_DINT(aBuf[i + 1 + nKeyLen]) <> 34 THEN
                    bOk := FALSE;
                END_IF;
            END_IF;
        ELSE
            bOk := FALSE;
        END_IF;

        IF bOk THEN
            (* 跳过空白找冒号 *)
            j := i + nKeyLen + 2;
            WHILE (j < nLen) AND ((BYTE_TO_DINT(aBuf[j]) = 32)
                                  OR (BYTE_TO_DINT(aBuf[j]) = 9)
                                  OR (BYTE_TO_DINT(aBuf[j]) = 13)
                                  OR (BYTE_TO_DINT(aBuf[j]) = 10)) DO
                j := j + 1;
            END_WHILE;
            IF (j < nLen) AND (BYTE_TO_DINT(aBuf[j]) = 58) THEN
                j := j + 1;
                WHILE (j < nLen) AND ((BYTE_TO_DINT(aBuf[j]) = 32)
                                      OR (BYTE_TO_DINT(aBuf[j]) = 9)
                                      OR (BYTE_TO_DINT(aBuf[j]) = 13)
                                      OR (BYTE_TO_DINT(aBuf[j]) = 10)) DO
                    j := j + 1;
                END_WHILE;
                IF j < nLen THEN
                    bHit := TRUE;
                    IF BYTE_TO_DINT(aBuf[j]) = 34 THEN
                        (* 字符串值：以未转义引号收尾 *)
                        bStr := TRUE;
                        nStart := j + 1;
                        nEnd := j + 1;
                        bClosed := FALSE;
                        j := j + 1;
                        WHILE j < nLen DO
                            IF BYTE_TO_DINT(aBuf[j]) = 92 THEN     (* '\\' 转义 *)
                                j := j + 2;
                            ELSIF BYTE_TO_DINT(aBuf[j]) = 34 THEN
                                nEnd := j - 1;
                                bClosed := TRUE;                    (* 收尾引号不计入区间 *)
                                j := nLen;                          (* 结束扫描 *)
                            ELSE
                                j := j + 1;
                            END_IF;
                        END_WHILE;
                        IF NOT bClosed THEN
                            nEnd := nLen - 1;                       (* 未闭合：取到帧尾 *)
                        END_IF;
                    ELSE
                        (* 数字/布尔/null：到逗号、右花括号或右方括号为止，去尾空白 *)
                        bStr := FALSE;
                        nStart := j;
                        nEnd := j;
                        bClosed := FALSE;
                        WHILE j < nLen DO
                            nCh := BYTE_TO_DINT(aBuf[j]);
                            IF (nCh = 44) OR (nCh = 125) OR (nCh = 93) THEN
                                nEnd := j - 1;
                                bClosed := TRUE;
                                j := nLen;
                            ELSE
                                j := j + 1;
                            END_IF;
                        END_WHILE;
                        IF NOT bClosed THEN
                            nEnd := nLen - 1;
                        END_IF;
                        WHILE (nEnd >= nStart) AND ((BYTE_TO_DINT(aBuf[nEnd]) = 32)
                                                    OR (BYTE_TO_DINT(aBuf[nEnd]) = 9)) DO
                            nEnd := nEnd - 1;
                        END_WHILE;
                    END_IF;
                END_IF;
            END_IF;
        END_IF;
    END_IF;

    IF bHit THEN
        IF bFound THEN
            bDupKey := TRUE;
        ELSE
            bFound := TRUE;
            bIsString := bStr;
            nValStart := nStart;
            nValEnd := nEnd;
        END_IF;
        i := nLen;                              (* 首个命中即为结果 *)
    ELSE
        i := i + 1;
    END_IF;
END_WHILE;

FC_DL_JsonKeyFind := bFound;

END_FUNCTION
