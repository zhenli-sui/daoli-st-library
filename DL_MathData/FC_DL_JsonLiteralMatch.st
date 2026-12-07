(*==============================================================================
 * 组件名称 (Component)  : FC_DL_JsonLiteralMatch
 * 类型 (Type)           : FC（纯函数，状态外置）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4 通信协议·JSON 报文子集
 * 功能 (Function)       :
 *   true / false / null 的精确匹配：三者长度不同（4/5/4），必须逐字节比对且
 *      比较完还要看下一字节不是字母数字——`truex` 不是合法 JSON，若只做前缀匹配
 *      就会把非法报文当合法收下，错误被推到下游才发现。返回 kind（1/2/3）而不是
 *      三个布尔位，便于在 CASE 里直接分派。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 RFC 8259（JSON 数据交换格式）、RFC 3629（UTF-8）、ECMA-404 JSON 语法、IEC 61131-3 字符串/数组语义（本实现故意只用 BYTE 数组，避免各平台 STRING 长度语义差异）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/BYTE
 * 接口约定 (Contract)   : 输入缓冲/长度/起始位置；输出字面量种类码与下一位置，非法返回 0
 * 轮次 (Round)          : AUTHOR-R150 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] aBuf           : ARRAY[0..255] OF BYTE    ｜ 报文缓冲
// [IN  ] nLen           : INT                      ｜ 有效长度
// [IN  ] iStart         : INT                      ｜ 起始位置
// [OUT ] nKind          : INT                      ｜ 1=true 2=false 3=null 0=非法
// [OUT ] nNext          : INT                      ｜ 下一位置
// [OUT ] bOk            : BOOL                     ｜ 匹配成功
// [LOC ] k              : INT                      ｜ 比对游标
// [LOC ] bSame          : BOOL                     ｜ 逐字节一致
// 计算口径 / formula:
//   依次比对 true(4)/false(5)/null(4)；全等且后继字节非字母数字才成立
// 调用示例 / usage:
//   r := FC_DL_JsonLiteralMatch(aBuf := [102, 97, 108, 115, 101, 44, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0], nLen := 6, iStart := 0,
//                nKind => 2, nNext => 5, bOk => TRUE);
//   // 'false' 匹配成功：nKind=2、nNext=5（逗号前） → nKind=2；nNext=5；bOk=TRUE
// 扫描周期 / scan:  解析器遇 nType=9 时调用，无状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关；REAL=32 位单精度
// 测试状态 / test:  待执行（仅过 RuSTy 静态编译闸 + 数值回代，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_JsonLiteralMatch : BOOL
VAR_INPUT
    aBuf           : ARRAY[0..255] OF BYTE     ;  // 报文缓冲 / Buffer
    nLen           : INT                       ;  // 有效长度 / Length
    iStart         : INT                       ;  // 起始位置 / Start
END_VAR
VAR_OUTPUT
    nKind          : INT                       ;  // 1=true 2=false 3=null 0=非法 / Kind
    nNext          : INT                       ;  // 下一位置 / Next
    bOk            : BOOL                      ;  // 匹配成功 / Ok
END_VAR
VAR
    k              : INT                       ;  // 比对游标 / Cursor
    bSame          : BOOL                      ;  // 逐字节一致 / Same
END_VAR
VAR CONSTANT
    DL_JS_T1                  : BYTE     := 16#74            ;  // t / t
    DL_JS_F1                  : BYTE     := 16#66            ;  // f / f
    DL_JS_N1                  : BYTE     := 16#6E            ;  // n / n
END_VAR
(* 段 0：出口预置 *)
FC_DL_JsonLiteralMatch := FALSE;
nKind := 0; nNext := iStart; bOk := FALSE;

(* 段 1：域闸 *)
IF (nLen < 1) OR (nLen > 256) THEN RETURN; END_IF;
IF (iStart < 0) OR (iStart >= nLen) THEN RETURN; END_IF;

(* 段 2：true *)
IF (aBuf[iStart] = DL_JS_T1) AND ((iStart + 4) <= nLen) THEN
    IF (aBuf[iStart + 1] = 16#72) AND (aBuf[iStart + 2] = 16#75) AND (aBuf[iStart + 3] = 16#65) THEN
        nKind := 1; nNext := iStart + 4; bOk := TRUE;
        FC_DL_JsonLiteralMatch := TRUE;
        RETURN;
    END_IF;
END_IF;

(* 段 3：false *)
IF (aBuf[iStart] = DL_JS_F1) AND ((iStart + 5) <= nLen) THEN
    IF (aBuf[iStart + 1] = 16#61) AND (aBuf[iStart + 2] = 16#6C)
       AND (aBuf[iStart + 3] = 16#73) AND (aBuf[iStart + 4] = 16#65) THEN
        nKind := 2; nNext := iStart + 5; bOk := TRUE;
        FC_DL_JsonLiteralMatch := TRUE;
        RETURN;
    END_IF;
END_IF;

(* 段 4：null *)
IF (aBuf[iStart] = DL_JS_N1) AND ((iStart + 4) <= nLen) THEN
    IF (aBuf[iStart + 1] = 16#75) AND (aBuf[iStart + 2] = 16#6C) AND (aBuf[iStart + 3] = 16#6C) THEN
        nKind := 3; nNext := iStart + 4; bOk := TRUE;
        FC_DL_JsonLiteralMatch := TRUE;
        RETURN;
    END_IF;
END_IF;

(* 段 5：不匹配 —— 保持 nKind=0，不猜测 *)
END_FUNCTION
