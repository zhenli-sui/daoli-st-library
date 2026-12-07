(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SimPeerLatencyJitter
 * 类型 (Type)           : FC（纯函数，状态外置）
 * 目录 (Category)       : DL_Device ｜ 桶 B8
 * 功能 (Function)       :
 *   生成对端应答时延（基准 + 单频正弦抖动），并给出超时判别与余量，供主站轮询仿真用。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 IEC 61131-3 仿真建模惯例、IEEE 1588 时钟同步语义（链路时序）、NAMUR NE 43（4-20 mA 故障电流带）、VDI/VDE 3845（阀门执行器）、ISO 13849-1 附录（MTBF/MTTR 可用度）、ASM/ISA-88 批次节拍模型
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/BYTE
 * 接口约定 (Contract)   : 纯函数；抖动为确定性谐波，同一时钟输入必得同一时延，便于回归比对
 * 轮次 (Round)          : AUTHOR-R153 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] rClockS        : REAL                     ｜ 仿真时钟（秒）
// [IN  ] rBaseMs        : REAL                     ｜ 基准应答时延（ms）
// [IN  ] rAmpMs         : REAL                     ｜ 抖动幅值（ms）
// [IN  ] rFreqHz        : REAL                     ｜ 抖动频率（Hz）
// [IN  ] rTimeoutMs     : REAL                     ｜ 主站应答超时（ms）
// [OUT ] rLatencyMs     : REAL                     ｜ 本拍应答时延（ms，≥0.5）
// [OUT ] bTimeout       : BOOL                     ｜ 是否超时
// [OUT ] rMarginMs      : REAL                     ｜ 超时余量（ms）
// [OUT ] rUtilPct       : REAL                     ｜ 超时预算占用率（%）
// [LOC ] rLat           : REAL                     ｜ 时延工作值
// [LOC ] rPh            : REAL                     ｜ 角频率×时间
// 计算口径 / formula:
//   lat=base+amp*sin(2π f t)，下限 0.5 ms；timeout=lat>limit；util=lat/limit*100
// 调用示例 / usage:
//   r := FC_DL_SimPeerLatencyJitter(rClockS := 0.25, rBaseMs := 20.0, rAmpMs := 5.0,
//                rFreqHz := 1.0, rTimeoutMs := 30.0, rLatencyMs => 25.0,
//                bTimeout => FALSE, rMarginMs => 5.0, rUtilPct => 83.3333);
//   // t=0.25 s 时达峰，时延 25 ms，余量 5 ms → rLatencyMs=25.0；bTimeout=FALSE；rMarginMs=5.0；rUtilPct=83.3333
// 扫描周期 / scan:  纯函数，每轮询拍调用一次；抖动频率建议 ≤ 0.5×轮询频率以避免混叠
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关；REAL=32 位单精度
// 测试状态 / test:  待执行（仅过 RuSTy 静态编译闸 + 数值回代，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_SimPeerLatencyJitter : BOOL
VAR_INPUT
    rClockS        : REAL                      ;  // 仿真时钟（秒） / 
    rBaseMs        : REAL                      ;  // 基准应答时延（ms） / 
    rAmpMs         : REAL                      ;  // 抖动幅值（ms） / 
    rFreqHz        : REAL                      ;  // 抖动频率（Hz） / 
    rTimeoutMs     : REAL                      ;  // 主站应答超时（ms） / 
END_VAR
VAR_OUTPUT
    rLatencyMs     : REAL                      ;  // 本拍应答时延（ms，≥0.5） / 
    bTimeout       : BOOL                      ;  // 是否超时 / 
    rMarginMs      : REAL                      ;  // 超时余量（ms） / 
    rUtilPct       : REAL                      ;  // 超时预算占用率（%） / 
END_VAR
VAR
    rLat           : REAL                      ;  // 时延工作值 / 
    rPh            : REAL                      ;  // 角频率×时间 / 
END_VAR
VAR CONSTANT
    TWO_PI                    : REAL     := 6.2831853        ;  // 2π / two pi
    LAT_MIN_MS                : REAL     := 0.5              ;  // 时延下限 / min latency
END_VAR
rPh := TWO_PI * rFreqHz * rClockS;
rLat := rBaseMs + rAmpMs * SIN(rPh);
IF rLat < LAT_MIN_MS THEN
    rLat := LAT_MIN_MS;
END_IF;
rLatencyMs := rLat;
IF rTimeoutMs > 0.0 THEN
    rUtilPct := 100.0 * rLat / rTimeoutMs;
ELSE
    rUtilPct := 100.0;
END_IF;
bTimeout := rLat > rTimeoutMs;
rMarginMs := rTimeoutMs - rLat;
END_FUNCTION
