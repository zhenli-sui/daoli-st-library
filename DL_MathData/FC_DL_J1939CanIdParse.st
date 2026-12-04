(*==============================================================================
 * 组件名称 (Component)  : FC_DL_J1939CanIdParse
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4 通信协议·J1939 标识符层
 * 功能 (Function)       :
 *   把 29 位扩展 CAN 标识符拆成 优先级 / 数据页 / PDU 格式 / PDU 特定域 / 源地址，
 *   并按 PDU1(<240) 与 PDU2(>=240) 两种规则还原 PGN。PDU1 的 PS 域是目的地址、
 *   不属于 PGN；把它算进 PGN 会让「发往 A 的请求」和「发往 B 的请求」变成两个
 *   不同的参数组，参数组过滤表整张对不上号。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 SAE J1939-21（链路层，标识符
 *                         与 PGN 定义 4.2 节）、SAE J1939-71（应用层参数组）、
 *                         SAE J1939-73（诊断报文 DM1/DM2）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；纯整数运算，
 *                         零厂商私有库，不碰 CAN 控制器收发
 * 接口约定 (Contract)   : 标识符用 DINT 传 0..536870911（2^29-1），不用 DWORD，
 *                         避免各平台 32 位右移的符号扩展差异
 * 轮次 (Round)          : AUTHOR-R138 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
//   nCanId      : 29 位标识符，bit0..7 源地址、bit8..15 PS、bit16..23 PF、
//                 bit24 数据页 DP、bit25 扩展数据页 EDP、bit26..28 优先级
//   nPriority   : 0..7，数值越小优先级越高（0 最高）
//   nPgn        : 参数组号；PDU1 时低字节恒 0（目的地址不在 PGN 内）
//   bPdu1       : PF<240 为点对点（PDU1），否则为广播（PDU2）
// 计算口径 / formula:
//   PGN = DP*65536 + PF*256 + (PF<240 ? 0 : PS)
// 调用示例 / usage:
//   bOk := FC_DL_J1939CanIdParse(nCanId := 419087872, nPgn => nPgn,
//           nSrcAddr => nSrc, nDstAddr => nDst, bPdu1 => bPdu1);
//   // 0x18FECA00 -> 优先级 6、PGN 65226(0xFECA)、源地址 0
// 扫描周期 / 每收到一帧调用一次；纯函数无状态
// 运行环境 / env: IEC 61131-3 标准 ST；不引用 GVL，无物理地址，可原样移植
// 测试状态 / test: 待执行（仅过静态编译闸，未做运行期核对）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_J1939CanIdParse : BOOL
VAR_INPUT
    nCanId  : DINT;   // 29 位扩展标识符 [0..536870911]
END_VAR
VAR_OUTPUT
    nPriority  : INT;    // 优先级 [0..7]
    nPgn       : DINT;   // 参数组号 [0..131071]
    nSrcAddr   : INT;    // 源地址 [0..255]
    nDstAddr   : INT;    // 目的地址 [0..255]，PDU2 时为 255(全局)
    bPdu1      : BOOL;   // TRUE=点对点 PDU1
    nDataPage  : INT;    // 数据页 DP [0..1]
END_VAR
VAR
    nPf : INT;
    nPs : INT;
END_VAR

// 段 1｜预置（越界时输出必须是确定值，不能留上一帧残值）
nPriority := 0;
nPgn := 0;
nSrcAddr := 0;
nDstAddr := 255;
bPdu1 := FALSE;
nDataPage := 0;

// 段 2｜范围守卫
IF (nCanId < 0) OR (nCanId > 536870911) THEN
    FC_DL_J1939CanIdParse := FALSE;
    RETURN;
END_IF;

// 段 3｜逐域拆分
nPriority := DINT_TO_INT(nCanId / 67108864);          // bit26..28
nDataPage := DINT_TO_INT((nCanId / 16777216) MOD 2);   // bit24（不含 EDP）
nPf := DINT_TO_INT((nCanId / 65536) MOD 256);          // bit16..23
nPs := DINT_TO_INT((nCanId / 256) MOD 256);            // bit8..15
nSrcAddr := DINT_TO_INT(nCanId MOD 256);               // bit0..7

// 段 4｜PGN 还原
IF nPf < 240 THEN
    bPdu1 := TRUE;
    nDstAddr := nPs;
    nPgn := nDataPage * 65536 + nPf * 256;
ELSE
    bPdu1 := FALSE;
    nDstAddr := 255;
    nPgn := nDataPage * 65536 + nPf * 256 + nPs;
END_IF;

FC_DL_J1939CanIdParse := TRUE;
END_FUNCTION
