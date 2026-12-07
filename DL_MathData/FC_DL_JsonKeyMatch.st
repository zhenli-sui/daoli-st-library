(*==============================================================================
 * 组件名称 (Component)  : FC_DL_JsonKeyMatch
 * 类型 (Type)           : FC（纯函数，状态外置）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4 通信协议·JSON 报文子集
 * 功能 (Function)       :
 *   按键名定位值起点，并统计同名键出现次数。注意 JSON 允许重复键且未定义语义，
 *      多数实现"后者覆盖"，但配方下发场景里重复键往往是上位机拼装错误，静默取后者
 *      会把错误配方投下去。本件把出现次数一并输出，调用方可以据此拒收。键匹配要求
 *      整词相等（前引号后引号都对齐），不做子串匹配，避免 "sp" 命中 "spd"。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 RFC 8259（JSON 数据交换格式）、RFC 3629（UTF-8）、ECMA-404 JSON 语法、IEC 61131-3 字符串/数组语义（本实现故意只用 BYTE 数组，避免各平台 STRING 长度语义差异）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/BYTE
 * 接口约定 (Contract)   : 输入缓冲、长度、键字节、键长；输出是否找到、值起始位置、出现次数
 * 轮次 (Round)          : AUTHOR-R150 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] aBuf           : ARRAY[0..255] OF BYTE    ｜ 报文缓冲
// [IN  ] nLen           : INT                      ｜ 有效长度
// [IN  ] aKey           : ARRAY[0..15] OF BYTE     ｜ 键名字节
// [IN  ] nKeyLen        : INT                      ｜ 键长 1..16
// [OUT ] bFound         : BOOL                     ｜ 找到键
// [OUT ] nValPos        : INT                      ｜ 值起始位置
// [OUT ] nOccur         : INT                      ｜ 出现次数
// [OUT ] bOk            : BOOL                     ｜ 输入有效
// [LOC ] k              : INT                      ｜ 扫描游标
// [LOC ] j              : INT                      ｜ 值定位游标
// [LOC ] n              : INT                      ｜ 键内偏移
// [LOC ] bSame          : BOOL                     ｜ 整词一致
// 计算口径 / formula:
//   扫描 "键" 序列（整词），其后跳空白，遇 ':' 再跳空白 → 值起点；出现次数累加
// 调用示例 / usage:
//   r := FC_DL_JsonKeyMatch(aBuf := [123, 34, 115, 112, 34, 58, 49, 50, 46, 53, 44, 34, 117, 34, 58, 50, 125, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0], nLen := 17, aKey := [115, 112, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0],
//                nKeyLen := 2, bFound => TRUE, nValPos => 6,
//                nOccur => 1, bOk => TRUE);
//   // 键 "sp" 命中 1 次，值起点在偏移 6（'1'） → bFound=TRUE；nValPos=6；nOccur=1；bOk=TRUE
// 扫描周期 / scan:  解析器取字段时调用，无状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关；REAL=32 位单精度
// 测试状态 / test:  待执行（仅过 RuSTy 静态编译闸 + 数值回代，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_JsonKeyMatch : BOOL
VAR_INPUT
    aBuf           : ARRAY[0..255] OF BYTE     ;  // 报文缓冲 / Buffer
    nLen           : INT                       ;  // 有效长度 / Length
    aKey           : ARRAY[0..15] OF BYTE      ;  // 键名字节 / Key bytes
    nKeyLen        : INT                       ;  // 键长 1..16 / Key length
END_VAR
VAR_OUTPUT
    bFound         : BOOL                      ;  // 找到键 / Found
    nValPos        : INT                       ;  // 值起始位置 / Value position
    nOccur         : INT                       ;  // 出现次数 / Occurrences
    bOk            : BOOL                      ;  // 输入有效 / Valid
END_VAR
VAR
    k              : INT                       ;  // 扫描游标 / Cursor
    j              : INT                       ;  // 值定位游标 / Value cursor
    n              : INT                       ;  // 键内偏移 / Key offset
    bSame          : BOOL                      ;  // 整词一致 / Whole match
END_VAR
VAR CONSTANT
    DL_JS_QUOTE               : BYTE     := 16#22            ;  // 双引号 / Quote
    DL_JS_COLON               : BYTE     := 16#3A            ;  // 冒号 / Colon
END_VAR
(* 段 0：出口预置 *)
FC_DL_JsonKeyMatch := FALSE;
bFound := FALSE; nValPos := 0; nOccur := 0; bOk := FALSE;

(* 段 1：域闸 *)
IF (nLen < 1) OR (nLen > 256) THEN RETURN; END_IF;
IF (nKeyLen < 1) OR (nKeyLen > 16) THEN RETURN; END_IF;

(* 段 2：整词扫描 *)
k := 0;
WHILE k < nLen DO
    IF (aBuf[k] = DL_JS_QUOTE) AND ((k + nKeyLen + 1) < nLen) THEN
        bSame := TRUE;
        FOR n := 0 TO nKeyLen - 1 DO
            IF aBuf[k + 1 + n] <> aKey[n] THEN bSame := FALSE; END_IF;
        END_FOR;
        IF bSame AND (aBuf[k + 1 + nKeyLen] = DL_JS_QUOTE) THEN
            nOccur := nOccur + 1;
            j := k + nKeyLen + 2;
            WHILE (j < nLen) AND ((aBuf[j] = 16#20) OR (aBuf[j] = 16#09)) DO
                j := j + 1;
            END_WHILE;
            IF (j < nLen) AND (aBuf[j] = DL_JS_COLON) THEN
                j := j + 1;
                WHILE (j < nLen) AND ((aBuf[j] = 16#20) OR (aBuf[j] = 16#09)) DO
                    j := j + 1;
                END_WHILE;
                IF (NOT bFound) AND (j < nLen) THEN
                    nValPos := j;
                    bFound := TRUE;
                END_IF;
            END_IF;
            k := k + nKeyLen + 1;
        END_IF;
    END_IF;
    k := k + 1;
END_WHILE;

bOk := TRUE;
FC_DL_JsonKeyMatch := bFound;
END_FUNCTION
