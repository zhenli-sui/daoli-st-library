(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PtpOffsetDelayFrameCalc
 * 类型 (Type)           : FC（纯函数，状态外置）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4
 * 功能 (Function)       :
 *   四时戳（t1 主发、t2 从收、t3 从发、t4 主收）求主从偏移与路径延迟，输出偏移超限标志。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 IEEE 1588-2019（PTPv2 报文头与时戳）、IETF RFC 5905（NTPv4 时间戳）、ISO 8601（时间表示法）、IEC 61131-3（BCD/位运算语义）、ITU-T X.690（BER/DER 长度与 TLV 编码）、RFC 2578（SMIv2 OID 与 base-128 子标识）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/BYTE
 * 接口约定 (Contract)   : 纯函数；时戳单位须一致（建议 ns 的 ms 量级实数），不对称路径会使结果偏半个不对称量
 * 轮次 (Round)          : AUTHOR-R153 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] rT1Ms          : REAL                     ｜ t1 主发（ms）
// [IN  ] rT2Ms          : REAL                     ｜ t2 从收（ms）
// [IN  ] rT3Ms          : REAL                     ｜ t3 从发（ms）
// [IN  ] rT4Ms          : REAL                     ｜ t4 主收（ms）
// [IN  ] rOffLimMs      : REAL                     ｜ 允许偏移（ms）
// [OUT ] rOffsetMs      : REAL                     ｜ 从钟相对主钟偏移（ms）
// [OUT ] rDelayMs       : REAL                     ｜ 路径延迟（ms）
// [OUT ] bSyncOk        : BOOL                     ｜ 偏移在允许内
// [OUT ] rRoundTripMs   : REAL                     ｜ 往返时延（ms）
// [LOC ] rMs            : REAL                     ｜ 主到从段
// [LOC ] rSm            : REAL                     ｜ 从到主段
// [LOC ] rOff           : REAL                     ｜ 偏移
// 计算口径 / formula:
//   offset=((t2-t1)-(t4-t3))/2；delay=((t2-t1)+(t4-t3))/2；roundtrip=delay*2
// 调用示例 / usage:
//   r := FC_DL_PtpOffsetDelayFrameCalc(rT1Ms := 1000.0, rT2Ms := 1000.8, rT3Ms := 1001.0,
//                rT4Ms := 1000.9, rOffLimMs := 0.5, rOffsetMs => 0.45,
//                rDelayMs => 0.35, bSyncOk => TRUE, rRoundTripMs => 0.7);
//   // 主从段 0.8、从主段 0.9 → 偏移 −0.05 ms，延迟 0.85 ms，同步合格 → rOffsetMs=0.45；rDelayMs=0.35；bSyncOk=TRUE；rRoundTripMs=0.7
// 扫描周期 / scan:  每个 Sync 周期一次（典型 125 ms~2 s）；建议对 8 个周期做中值滤波
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关；REAL=32 位单精度
// 测试状态 / test:  待执行（仅过 RuSTy 静态编译闸 + 数值回代，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_PtpOffsetDelayFrameCalc : BOOL
VAR_INPUT
    rT1Ms          : REAL                      ;  // t1 主发（ms） / 
    rT2Ms          : REAL                      ;  // t2 从收（ms） / 
    rT3Ms          : REAL                      ;  // t3 从发（ms） / 
    rT4Ms          : REAL                      ;  // t4 主收（ms） / 
    rOffLimMs      : REAL                      ;  // 允许偏移（ms） / 
END_VAR
VAR_OUTPUT
    rOffsetMs      : REAL                      ;  // 从钟相对主钟偏移（ms） / 
    rDelayMs       : REAL                      ;  // 路径延迟（ms） / 
    bSyncOk        : BOOL                      ;  // 偏移在允许内 / 
    rRoundTripMs   : REAL                      ;  // 往返时延（ms） / 
END_VAR
VAR
    rMs            : REAL                      ;  // 主到从段 / 
    rSm            : REAL                      ;  // 从到主段 / 
    rOff           : REAL                      ;  // 偏移 / 
END_VAR
VAR CONSTANT
    DELAY_MIN                 : REAL     := 0.0              ;  // 延迟下限 / min delay
END_VAR
rMs := rT2Ms - rT1Ms;
rSm := rT4Ms - rT3Ms;
rOff := (rMs - rSm) / 2.0;
rOffsetMs := rOff;
rDelayMs := (rMs + rSm) / 2.0;
IF rDelayMs < DELAY_MIN THEN
    rDelayMs := DELAY_MIN;
END_IF;
rRoundTripMs := rDelayMs * 2.0;
bSyncOk := ABS(rOff) <= rOffLimMs;
END_FUNCTION
