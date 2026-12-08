(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CoapObserveSeqFrameCheck
 * 类型 (Type)           : FC（纯函数，状态外置）
 * 目录 (Category)       : DL_Comm ｜ 桶 B4 通信·CoAP·Observe 序号
 * 功能 (Function)       :
 *   CoAP Observe 通知序号的新旧判定（RFC 7641 §4.4 序列号算术）。
 *     24 位空间回绕：diff = cur − prev，若为负则加 2²⁴；
 *     新鲜当且仅当 0 < diff < 2²³。
 *   为什么不能简单比大小：序号从 0xFFFFFF 回到 0 时，简单比较会把新值判旧，
 *   订阅端从此永久丢弃后续通知，界面卡在最后一次读数的假象上。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 ETG.1000 EtherCAT 规范、IEC 61158/61784 PROFINET、RFC 7252 CoAP、RFC 7641 Observe、LoRaWAN 1.0.3 规范、EnDat 2.2 手册
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/BYTE
 * 接口约定 (Contract)   : 序号为 24 位；输出 gap 供丢包统计
 * 轮次 (Round)          : AUTHOR-R159 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] diPrev         : DINT                     ｜ 上一序号（0..16777215）
// [IN  ] diCur          : DINT                     ｜ 当前序号（0..16777215）
// [OUT ] bNewer         : BOOL                     ｜ 是新通知
// [OUT ] diGap          : DINT                     ｜ 序号间隔
// [OUT ] bWrapped       : BOOL                     ｜ 发生回绕
// [LOC ] diD            : DINT                     ｜ 差值
// 计算口径 / formula:
//   diff = (cur−prev) mod 2²⁴；newer = 0 < diff < 2²³
// 调用示例 / usage:
//   r := FC_DL_CoapObserveSeqFrameCheck(diPrev := 100, diCur := 105, bNewer => TRUE,
//                diGap => 5, bWrapped => FALSE);
//   // 100 → 105 → 新通知，间隔 5 → bNewer=TRUE；diGap=5；bWrapped=FALSE
// 扫描周期 / scan:  事件触发（每收到一条通知）
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关；REAL=32 位单精度
// 测试状态 / test:  待执行（仅过 RuSTy 静态编译闸 + 数值回代，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_CoapObserveSeqFrameCheck : BOOL
VAR_INPUT
    diPrev         : DINT                      ;  // 上一序号（0..16777215） / previous seq
    diCur          : DINT                      ;  // 当前序号（0..16777215） / current seq
END_VAR
VAR_OUTPUT
    bNewer         : BOOL                      ;  // 是新通知 / newer
    diGap          : DINT                      ;  // 序号间隔 / gap
    bWrapped       : BOOL                      ;  // 发生回绕 / wrapped
END_VAR
VAR
    diD            : DINT                      ;  // 差值 / difference
END_VAR
VAR CONSTANT
    SPACE                     : DINT     := 16777216         ;  // 2²⁴ / sequence space
    HALF                      : DINT     := 8388608          ;  // 2²³ / half space
END_VAR
diD := diCur - diPrev;
bWrapped := FALSE;

IF diD < 0 THEN
    diD := diD + 16777216;
    bWrapped := TRUE;
END_IF;

diGap := diD;
bNewer := (diD > 0) AND (diD < 8388608);

FC_DL_CoapObserveSeqFrameCheck := bNewer;
END_FUNCTION
