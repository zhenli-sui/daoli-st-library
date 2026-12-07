(*==============================================================================
 * 组件名称 (Component)  : FC_DL_EnipMultipleServiceOffsetTable
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4 通信·协议·数据格式·EtherNet/IP
 * 功能 (Function)       :
 *   CIP 服务 0x0A（Multiple_Service_Packet）的服务数据由「偏移数组 + 依次排列的
 *   子服务报文体」组成。本件只做一件事：**给定各子报文长度，算出偏移表与总长**。
 *   ① 偏移是相对"服务数据起点"计，不是相对报文起点，也不是相对 CPF 起点——
 *      用错基准会让偏移恒小 2 字节，对端把第一个子服务的服务码读成偏移高位；
 *   ② 第一个子报文之前要先排 n 个 2 字节偏移，故首偏移 = 2×n（服务码本身不计）；
 *   ③ 每个子报文须各自偶数化后再排下一个——CIP 要求子报文体边界对齐到偶数字节，
 *      少补一个 0x00 会让第二个子服务的类段读错位。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 ODVA《CIP Vol 1》第 3-5.5.4 节
 *                         （Multiple_Service_Packet 请求/应答结构与偏移语义）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 INT
 * 接口约定 (Contract)   : 1 ≤ nSubCount ≤ 8；anSubLen 元素为子报文**原始**长度（未补位）
 * 轮次 (Round)          : AUTHOR-R142 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN ] nSubCount : INT ｜ 子服务个数 1..8
// [IN ] anSubLen  : ARRAY[1..8] OF INT ｜ 各子报文原始字节数（含服务码，不含补位）
// [OUT] anOffset  : ARRAY[1..8] OF INT ｜ 各子报文在服务数据内的偏移
// [OUT] nTotalLen : INT ｜ 服务数据总字节数（含偏移表与各子报文补位）
// [OUT] nPadCount : INT ｜ 因偶数化补入的填充字节个数
// [OUT] bBad      : BOOL ｜ 入参越界
// [RET] 成功      : BOOL
// 计算口径 / formula: off[1]=2n；off[i+1]=off[i]+len[i]+pad(i)；total=off[n]+len[n]+pad(n)
// 调用示例 / usage:
//   // 两个子报文各 8 / 5 字节 → 偏移 4、12，总长 18
//   aLen[1] := 8; aLen[2] := 5;
//   bOk := FC_DL_EnipMultipleServiceOffsetTable(nSubCount := 2, anSubLen := aLen,
//            anOffset => aOff, nTotalLen => nT, nPadCount => nP, bBad => bB);
// 扫描周期 / scan:  每次组多服务请求调用一次；无状态，可重入
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_EnipMultipleServiceOffsetTable : BOOL
VAR_INPUT
    nSubCount : INT;                        // 子服务个数 / sub-request count
    anSubLen  : ARRAY[1..8] OF INT;         // 各子报文长度 / sub lengths
END_VAR
VAR_OUTPUT
    anOffset  : ARRAY[1..8] OF INT;         // 偏移表 / offsets
    nTotalLen : INT;                        // 总长度 / total length
    nPadCount : INT;                        // 填充数 / pad bytes
    bBad      : BOOL;                       // 入参非法 / bad input
END_VAR
VAR
    i         : INT;
    nCursor   : INT;
    nPad      : INT;
END_VAR
VAR CONSTANT
    DL_MAX_SUB  : INT := 8;
    DL_MIN_SUB  : INT := 1;
    DL_OFF_UNIT : INT := 2;   // 每个偏移占 2 字节 / offset word size
END_VAR

FC_DL_EnipMultipleServiceOffsetTable := FALSE;
nTotalLen := 0; nPadCount := 0; bBad := FALSE;
FOR i := 1 TO DL_MAX_SUB DO
    anOffset[i] := 0;
END_FOR;

// 段 1｜入参校验
IF (nSubCount < DL_MIN_SUB) OR (nSubCount > DL_MAX_SUB) THEN
    bBad := TRUE;
    RETURN;
END_IF;
FOR i := 1 TO nSubCount DO
    IF (anSubLen[i] < 1) OR (anSubLen[i] > 4000) THEN
        bBad := TRUE;
        RETURN;
    END_IF;
END_FOR;

// 段 2｜首偏移 = 偏移表自身长度（相对服务数据起点，服务码不计）
nCursor := nSubCount * DL_OFF_UNIT;

// 段 3｜逐个子报文排布：先记偏移，再按"原始长 + 偶数补齐"推进游标
FOR i := 1 TO nSubCount DO
    anOffset[i] := nCursor;
    nCursor := nCursor + anSubLen[i];
    nPad := anSubLen[i] MOD 2;
    IF nPad <> 0 THEN
        nCursor := nCursor + 1;
        nPadCount := nPadCount + 1;
    END_IF;
END_FOR;

nTotalLen := nCursor;
FC_DL_EnipMultipleServiceOffsetTable := TRUE;
END_FUNCTION
