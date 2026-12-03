(*==============================================================================
 * 组件名称 (Component)  : FC_DL_MqttVarintDecode
 * 类型 (Type)           : FC（MQTT 剩余长度变长整数解码 + 合法性判定）
 * 目录 (Category)       : DL_MathData
 * 功能 (Function)       : 从字节流解出 MQTT 剩余长度，同时做三类合法性判定：
 *                         ① 超过 4 字节（协议不允许）② 第 4 字节仍有续接位（溢出）
 *                         ③ 非最简编码（如 0x80 0x00 表示 0）。对端若发非最简编码，
 *                         按 3.1.1 属畸形报文，应断链而不是继续解析。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 OASIS MQTT Version 3.1.1
 *                         §2.2.3（含 4 字节上限与畸形报文处理）独立实现；未复制源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500 直接可用；纯整数运算。
 * 接口约定 (Contract)   : bBad=FALSE 时 nLen 与 nConsumed 才可信；bBad=TRUE 时
 *                         nConsumed 给出已读字节数，供调用方丢弃整帧后重新同步。
 * 轮次 (Round)          : AUTHOR-R125 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] aBuf     : ARRAY[0..3] OF BYTE ｜ 从剩余长度字段起始的字节
// [IN   ] nAvail   : INT ｜ aBuf 中可用字节数（含续接字节）
// [OUT  ] nLen     : DINT ｜ 解出的剩余长度值
// [OUT  ] nConsumed: INT ｜ 实际消耗字节数（1~4）
// [OUT  ] bBad     : BOOL ｜ 报文畸形（超长 / 溢出 / 非最简编码 / 可用字节不足）
// [OUT  ] nReason  : INT ｜ 0 正常 / 1 字节不足 / 2 超过 4 字节 / 3 第四字节续接位仍为 1 / 4 非最简编码
// 计算口径 / formula: v += (b AND 0x7F) << (7*k)，k 从 0 起
// 调用示例 / usage: FC_DL_MqttVarintDecode(aBuf := aRx, nAvail := nTail,
//   nLen => dwBodyLen, nConsumed => nC, bBad => bB, nReason => nWhy);
//   IF bB THEN 断链重连 ELSE 按 dwBodyLen 继续收包 END_IF
// 扫描周期 / scan:    FUNCTION 无状态；每收到一帧固定头后调用一次
// 运行环境 / env:   IEC 61131-3 标准 ST；CODESYS / TwinCAT / 汇川 / S7-1500 移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本件仅通过静态编译闸，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_MqttVarintDecode : INT
VAR_INPUT
    aBuf   : ARRAY[0..3] OF BYTE;
    nAvail : INT;
END_VAR
VAR_OUTPUT
    nLen      : DINT;
    nConsumed : INT;
    bBad      : BOOL;
    nReason   : INT;
END_VAR
VAR
    k      : INT;
    nB     : DINT;
    dwAcc  : DWORD;
    dwB    : DWORD;
    dwM7F  : DWORD;
    dw80   : DWORD;
    bCont  : BOOL;
END_VAR

FC_DL_MqttVarintDecode := 0;
nLen := 0;
nConsumed := 0;
bBad := FALSE;
nReason := 0;

dwM7F := 16#0000007F;
dw80 := 16#00000080;
dwAcc := 16#00000000;

IF nAvail <= 0 THEN
    bBad := TRUE;
    nReason := 1;
    RETURN;
END_IF;

k := 0;
bCont := TRUE;

WHILE bCont AND (k < 4) DO
    IF k >= nAvail THEN
        bBad := TRUE;
        nReason := 1;
        bCont := FALSE;
    ELSE
        dwB := BYTE_TO_DWORD(aBuf[k]);
        nB := DWORD_TO_DINT(dwB AND dwM7F);
        dwAcc := dwAcc OR SHL(DINT_TO_DWORD(nB), 7 * k);
        nConsumed := k + 1;
        bCont := (dwB AND dw80) <> 16#00000000;
        IF bCont AND (k = 3) THEN
            bBad := TRUE;
            nReason := 3;
        END_IF;
        k := k + 1;
    END_IF;
END_WHILE;

(* 非最简编码：多字节但末字节数据位为 0（例 0x80 0x00 表示 0） *)
IF (NOT bBad) AND (nConsumed > 1) THEN
    dwB := BYTE_TO_DWORD(aBuf[nConsumed - 1]);
    IF (dwB AND dwM7F) = 16#00000000 THEN
        bBad := TRUE;
        nReason := 4;
    END_IF;
END_IF;

nLen := DWORD_TO_DINT(dwAcc);
IF nLen < 0 THEN
    bBad := TRUE;
    nReason := 2;
    nLen := 0;
END_IF;

FC_DL_MqttVarintDecode := nConsumed;
END_FUNCTION
