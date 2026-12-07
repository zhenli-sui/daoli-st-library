(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CanFrameIdBuild
 * 类型 (Type)           : FC（J1939 字段 → 29 位 CAN 标识符组帧）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4 通信·协议·数据格式
 * 功能 (Function)       : IdDecode 的逆过程：由优先级、PGN、源地址、目标地址
 *                         还原 29 位标识符。关键点是 PDU1/PDU2 的判别必须由
 *                         PF 决定，而不是由调用方给的目标地址决定——否则把
 *                         广播报文发成点对点，总线上别的节点就收不到。
 *                         规则：PF<240 为 PDU1，PS 段填目标地址；PF>=240 为
 *                         PDU2，PS 段填组扩展（由 PGN 低字节带出），目标恒广播。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 SAE J1939-21（标识符组成、
 *                         PDU1/PDU2 组帧规则）独立实现；未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500 直接可用。
 * 接口约定 (Contract)   : 入参越界一律 bInvalid=TRUE 且 dwId 输出 0，绝不返回
 *                         一个"看起来能用"的错帧；PDU1 时忽略 nDa 之外的 PGN 低字节。
 * 轮次 (Round)          : AUTHOR-R126 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] nPriority : INT   ｜ 优先级 0~7（0 最高）
// [IN   ] diPgn     : DINT  ｜ 参数组编号 0~262143（0x3FFFF）
// [IN   ] nSa       : INT   ｜ 源地址 0~255
// [IN   ] nDa       : INT   ｜ 目标地址 0~255；255=广播（仅 PDU1 生效）
// [OUT  ] dwId      : DWORD ｜ 组好的标识符（扩展帧，低 29 位有效）
// [OUT  ] bInvalid  : BOOL  ｜ 入参越界
// 调用示例 / usage: FC_DL_CanFrameIdBuild(nPriority := 6, diPgn := 61444,
//   nSa := 3, nDa := 255, dwId => dwTxId, bInvalid => bBad);
//   IF NOT bBad THEN 发帧(dwTxId, aData, 8) END_IF
// 扫描周期 / scan:   纯函数；每次组帧调用一次，无内部状态
// 运行环境 / env:   IEC 61131-3 标准 ST；CODESYS / TwinCAT / 汇川 / S7-1500 通用
// 测试状态 / test:  待执行（仅过静态编译闸，未做总线级回环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_CanFrameIdBuild : INT
VAR_INPUT
    nPriority : INT;
    diPgn     : DINT;
    nSa       : INT;
    nDa       : INT;
END_VAR
VAR_OUTPUT
    dwId      : DWORD;
    bInvalid  : BOOL;
END_VAR
VAR
    nPF  : INT;
    nPS  : INT;
    diId : DINT;
    diPg : DINT;
END_VAR

FC_DL_CanFrameIdBuild := 0;
dwId := 16#00000000;
bInvalid := FALSE;

IF (nPriority < 0) OR (nPriority > 7) OR (nSa < 0) OR (nSa > 255)
   OR (nDa < 0) OR (nDa > 255) OR (diPgn < 0) OR (diPgn > 262143) THEN
    bInvalid := TRUE;
ELSE
    diPg := diPgn;
    nPF := DWORD_TO_INT(SHR(DINT_TO_DWORD(diPg), 8) AND 16#000000FF);
    nPS := DWORD_TO_INT(DINT_TO_DWORD(diPg) AND 16#000000FF);
    IF nPF < 240 THEN
        (* PDU1：PGN 低字节必须为 0，PS 段改填目标地址 *)
        IF nPS <> 0 THEN
            bInvalid := TRUE;   // 不是合法 PDU1 PGN
        ELSE
            diId := INT_TO_DINT(nPriority) * 67108864
                  + INT_TO_DINT(nPF) * 65536
                  + INT_TO_DINT(nDa) * 256
                  + INT_TO_DINT(nSa);
            dwId := DINT_TO_DWORD(diId);
        END_IF
    ELSE
        (* PDU2：PS 段就是 PGN 低字节，目标恒为广播，忽略 nDa *)
        diId := INT_TO_DINT(nPriority) * 67108864
              + INT_TO_DINT(nPF) * 65536
              + INT_TO_DINT(nPS) * 256
              + INT_TO_DINT(nSa);
        dwId := DINT_TO_DWORD(diId);
    END_IF
END_IF

IF bInvalid THEN
    dwId := 16#00000000;
END_IF

END_FUNCTION
