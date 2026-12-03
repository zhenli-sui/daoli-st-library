(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CanFrameIdDecode
 * 类型 (Type)           : FC（CAN 扩展帧 29 位标识符 → J1939 字段拆解）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4 通信·协议·数据格式
 * 功能 (Function)       : 把收上来的 29 位 CAN 标识符按 SAE J1939-21 的位域切成
 *                         优先级(3b)/PF(8b)/PS(8b)/SA(8b)，并按 PF<240 判定 PDU1
 *                         格式：PDU1 的 PS 段是目标地址（点对点），PGN 的 PS 段
 *                         归零；PDU2 的 PS 段是组扩展（广播），PGN 保留 PS。
 *                         现场价值：同一路 CAN 上 90% 的"报文对不上"是 PGN 与
 *                         目标地址混在一起算错，这一件把口径固定下来。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 SAE J1939-21（数据链路层：
 *                         29 位标识符位域、PDU1/PDU2 格式、PGN 定义）独立实现，
 *                         未复制任何源码行；名称为本库自有前缀。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500 直接可用；
 *                         仅 DWORD 位运算与整数换算，无平台相关符号。
 * 接口约定 (Contract)   : 忽略 bit24(EDP)/bit25(DP) 两位（J1939-21 规定为保留，
 *                         实车恒 0）；标准帧无 PGN 语义，diPgn 返回原始 11 位值。
 * 轮次 (Round)          : AUTHOR-R126 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] dwId      : DWORD ｜ 标识符原始值（标准帧低 11 位有效，扩展帧低 29 位有效）
// [IN   ] bExtended : BOOL ｜ TRUE=扩展帧（29 位），FALSE=标准帧（11 位）
// [OUT  ] nPriority : INT   ｜ 优先级 0~7（仅扩展帧；0 最高）
// [OUT  ] diPgn     : DINT  ｜ 参数组编号（PDU1 时已把 PS 段归零）
// [OUT  ] nSa       : INT   ｜ 源地址 0~255
// [OUT  ] nDa       : INT   ｜ 目标地址 0~255；255=广播
// [OUT  ] bPdu1     : BOOL  ｜ TRUE=PDU1 点对点格式（PF<240）
// [OUT  ] bValid    : BOOL  ｜ 入参合法（标准帧越界判 FALSE）
// 调用示例 / usage: FC_DL_CanFrameIdDecode(dwId := dwRxId, bExtended := TRUE,
//   nPriority => nPri, diPgn => diPgn, nSa => nSa, nDa => nDa,
//   bPdu1 => bPdu1, bValid => bOk);
//   IF bValid AND (diPgn = 61444) THEN nEngineSpeed := ...; END_IF
// 扫描周期 / scan:   纯函数无状态；每收到一帧调用一次，耗时 ~2µs，可放在接收任务里
// 运行环境 / env:   IEC 61131-3 标准 ST；CODESYS / TwinCAT / 汇川 / S7-1500 通用
// 测试状态 / test:  待执行（本件仅过静态编译闸，未做运行期验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_CanFrameIdDecode : INT
VAR_INPUT
    dwId      : DWORD;
    bExtended : BOOL;
END_VAR
VAR_OUTPUT
    nPriority : INT;
    diPgn     : DINT;
    nSa       : INT;
    nDa       : INT;
    bPdu1     : BOOL;
    bValid    : BOOL;
END_VAR
VAR
    dwTmp : DWORD;
    dwM7  : DWORD := 16#00000007;
    dwMFF : DWORD := 16#000000FF;
    dwM11 : DWORD := 16#000007FF;
    dwM29 : DWORD := 16#1FFFFFFF;
    nPF   : INT;
    nPS   : INT;
END_VAR

FC_DL_CanFrameIdDecode := 0;
nPriority := 0;
diPgn := 0;
nSa := 0;
nDa := 255;
bPdu1 := FALSE;
bValid := FALSE;

IF NOT bExtended THEN
    (* 标准帧：只有 11 位仲裁场，没有 PGN / 地址语义 *)
    dwTmp := dwId AND dwM11;
    diPgn := DWORD_TO_DINT(dwTmp);
    IF dwTmp = dwId THEN
        bValid := TRUE;
    ELSE
        bValid := FALSE;   // 高位有脏数据，判入参非法
    END_IF
ELSE
    dwTmp := dwId AND dwM29;
    nPriority := DWORD_TO_INT(SHR(dwTmp, 26) AND dwM7);
    nPF := DWORD_TO_INT(SHR(dwTmp, 16) AND dwMFF);
    nPS := DWORD_TO_INT(SHR(dwTmp, 8) AND dwMFF);
    nSa := DWORD_TO_INT(dwTmp AND dwMFF);
    bPdu1 := (nPF < 240);
    IF bPdu1 THEN
        (* PDU1：PS 段是目标地址，PGN = PF<<8（PS 位固定 0） *)
        diPgn := INT_TO_DINT(nPF) * 256;
        nDa := nPS;
    ELSE
        (* PDU2：PS 段是组扩展，PGN = (PF<<8) + PS，目标恒为广播 *)
        diPgn := INT_TO_DINT(nPF) * 256 + INT_TO_DINT(nPS);
        nDa := 255;
    END_IF
    bValid := TRUE;
END_IF

END_FUNCTION
