(*==============================================================================
 * 组件名称 (Component)  : FC_DL_MqttFixedHeaderLen
 * 类型 (Type)           : FC（MQTT 固定头长度计算与接收阶段一致性校验）
 * 目录 (Category)       : DL_MathData
 * 功能 (Function)       : 在只收到固定头若干字节时，算出「固定头实际占几字节」
 *                         （1 字节类型 + 1~4 字节剩余长度），并判断当前缓冲区
 *                         是否已够读出完整固定头；同时给出剩余长度是否可解析。
 *                         现场价值：接收状态机必须先知道固定头长度才能决定继续收
 *                         几字节，算错就会把可变头当剩余长度、整帧错位。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 OASIS MQTT Version 3.1.1
 *                         §2.2 固定头结构（类型字节 + 剩余长度字段）独立实现；
 *                         未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500 直接可用；纯整数运算。
 * 接口约定 (Contract)   : bNeedMore=TRUE 表示缓冲区不足，调用方应继续收；
 *                         bBad=TRUE 时 nHeaderLen 不可用（畸形或超 4 字节）。
 * 轮次 (Round)          : AUTHOR-R125 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] aBuf   : ARRAY[0..4] OF BYTE ｜ 已收到的固定头字节（首字节为类型字节）
// [IN   ] nAvail : INT ｜ aBuf 中有效字节数
// [OUT  ] nHeaderLen  : INT ｜ 固定头总字节数（1 + 1~4）；失败时为 0
// [OUT  ] dwRemaining : DWORD ｜ 剩余长度值（不含固定头本身）
// [OUT  ] nVarBytes   : INT ｜ 剩余长度字段占字节数
// [OUT  ] bNeedMore   : BOOL ｜ 缓冲区不足以判定固定头
// [OUT  ] bBad        : BOOL ｜ 畸形（非最简编码 / 超 4 字节）
// 计算口径 / formula: nHeaderLen = 1 + nVarBytes；整帧长度 = nHeaderLen + dwRemaining
// 调用示例 / usage: FC_DL_MqttFixedHeaderLen(aBuf := aRx, nAvail := nGot, nHeaderLen => nH,
//   dwRemaining => dwRem, nVarBytes => nV, bNeedMore => bMore, bBad => bBad);
//   IF bMore THEN 继续收 ELSE IF bBad THEN 断链 ELSE 等 nH+dwRem 字节再解析 END_IF
// 扫描周期 / scan:    FUNCTION 无状态；接收状态机每进一次缓冲区即调用
// 运行环境 / env:   IEC 61131-3 标准 ST；CODESYS / TwinCAT / 汇川 / S7-1500 移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本件仅通过静态编译闸，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_MqttFixedHeaderLen : INT
VAR_INPUT
    aBuf   : ARRAY[0..4] OF BYTE;
    nAvail : INT;
END_VAR
VAR_OUTPUT
    nHeaderLen  : INT;
    dwRemaining : DWORD;
    nVarBytes   : INT;
    bNeedMore   : BOOL;
    bBad        : BOOL;
END_VAR
VAR
    k     : INT;
    dwB   : DWORD;
    dwAcc : DWORD;
    dwM7F : DWORD;
    dw80  : DWORD;
    bCont : BOOL;
    nB    : DINT;
END_VAR

FC_DL_MqttFixedHeaderLen := 0;
nHeaderLen := 0;
dwRemaining := 16#00000000;
nVarBytes := 0;
bNeedMore := FALSE;
bBad := FALSE;

dwM7F := 16#0000007F;
dw80 := 16#00000080;
dwAcc := 16#00000000;

IF nAvail <= 0 THEN
    bNeedMore := TRUE;
    RETURN;
END_IF;

k := 1;                                        (* aBuf[0] 是类型字节 *)
bCont := TRUE;

WHILE bCont AND (k <= 4) DO
    IF k >= nAvail THEN
        bNeedMore := TRUE;
        bCont := FALSE;
    ELSE
        dwB := BYTE_TO_DWORD(aBuf[k]);
        nB := DWORD_TO_DINT(dwB AND dwM7F);
        dwAcc := dwAcc OR SHL(DINT_TO_DWORD(nB), 7 * (k - 1));
        nVarBytes := k;                        (* 已读到第 k 个剩余长度字节 *)
        bCont := (dwB AND dw80) <> 16#00000000;
        IF bCont AND (k = 4) THEN
            bBad := TRUE;                      (* 第 4 个字节仍带续接位 *)
        END_IF;
        k := k + 1;
    END_IF;
END_WHILE;

IF bNeedMore THEN
    RETURN;
END_IF;

IF bBad THEN
    RETURN;
END_IF;

(* 非最简编码检查 *)
IF nVarBytes > 1 THEN
    dwB := BYTE_TO_DWORD(aBuf[nVarBytes]);
    IF (dwB AND dwM7F) = 16#00000000 THEN
        bBad := TRUE;
        RETURN;
    END_IF;
END_IF;

dwRemaining := dwAcc;
nHeaderLen := 1 + nVarBytes;
FC_DL_MqttFixedHeaderLen := nHeaderLen;
END_FUNCTION
