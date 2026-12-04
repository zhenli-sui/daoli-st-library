(*==============================================================================
 * 组件名称 (Component)  : FC_DL_J1939CanIdBuild
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4 通信协议·J1939 标识符层
 * 功能 (Function)       :
 *   由 优先级 / PGN / 源地址 / 目的地址 组出 29 位标识符，是 CanIdParse 的逆运算。
 *   组帧侧最易错的是 PDU1：PGN 低字节必须为 0，目的地址只进 PS 域。若调用方把
 *   目的地址写进了 PGN，本函数直接判非法而不是静默纠正——静默纠正在总线上表现
 *   为「发得出去但没人应答」，现场极难定位。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 SAE J1939-21 第 4.2 节
 *                         标识符与 PGN 编码规则
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；纯整数
 * 接口约定 (Contract)   : 输出 DINT；优先级 0..7，PGN 0..131071，地址 0..255
 * 轮次 (Round)          : AUTHOR-R138 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
//   nPgn 低字节：PDU1(0..239) 必须为 0；PDU2(240..255) 即组扩展。
//   nDstAddr：PDU1 时必填（255 为全局请求），PDU2 时忽略。
// 计算口径 / formula:
//   Id = Pri*2^26 + DP*2^24 + PF*2^16 + PS*2^8 + SA
// 调用示例 / usage:
//   bOk := FC_DL_J1939CanIdBuild(nPriority := 6, nPgn := 65226,
//           nSrcAddr := 0, nDstAddr := 255, nCanId => nId);
// 扫描周期 / 事件触发（组帧前调用一次）
// 运行环境 / env: IEC 61131-3 标准 ST；零 GVL、零物理地址
// 测试状态 / test: 待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_J1939CanIdBuild : BOOL
VAR_INPUT
    nPriority : INT;    // [0..7]
    nPgn      : DINT;   // [0..131071]
    nSrcAddr  : INT;    // [0..255]
    nDstAddr  : INT;    // PDU1 目的地址 [0..255]
END_VAR
VAR_OUTPUT
    nCanId : DINT;      // 组出的 29 位标识符
    bPdu1  : BOOL;      // 该 PGN 属 PDU1
END_VAR
VAR
    nPf : INT;
    nPs : INT;
    nDp : INT;
    nPsUse : INT;
END_VAR

nCanId := 0;
bPdu1 := FALSE;

// 段 1｜范围守卫
IF (nPriority < 0) OR (nPriority > 7) THEN
    FC_DL_J1939CanIdBuild := FALSE;
    RETURN;
END_IF;
IF (nPgn < 0) OR (nPgn > 131071) THEN
    FC_DL_J1939CanIdBuild := FALSE;
    RETURN;
END_IF;
IF (nSrcAddr < 0) OR (nSrcAddr > 255) THEN
    FC_DL_J1939CanIdBuild := FALSE;
    RETURN;
END_IF;
IF (nDstAddr < 0) OR (nDstAddr > 255) THEN
    FC_DL_J1939CanIdBuild := FALSE;
    RETURN;
END_IF;

// 段 2｜拆 PGN
nDp := DINT_TO_INT((nPgn / 65536) MOD 2);
nPf := DINT_TO_INT((nPgn / 256) MOD 256);
nPs := DINT_TO_INT(nPgn MOD 256);

// 段 3｜PDU1 一致性检查
IF nPf < 240 THEN
    bPdu1 := TRUE;
    IF nPs <> 0 THEN
        FC_DL_J1939CanIdBuild := FALSE;   // PGN 低字节被写脏，拒绝组帧
        RETURN;
    END_IF;
    nPsUse := nDstAddr;
ELSE
    bPdu1 := FALSE;
    nPsUse := nPs;
END_IF;

// 段 4｜组帧
nCanId := nPriority * 67108864 + nDp * 16777216 + nPf * 65536 + nPsUse * 256 + nSrcAddr;
FC_DL_J1939CanIdBuild := TRUE;
END_FUNCTION
