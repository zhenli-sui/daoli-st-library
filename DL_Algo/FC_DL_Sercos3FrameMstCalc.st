(*==============================================================================
 * 组件名称 (Component)  : FC_DL_Sercos3FrameMstCalc
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Algo ｜ 桶 B4 通信·协议·数据格式（工业以太网与现场总线帧层）
 * 功能 (Function)       :
 *   Sercos III 主站同步电报（MST）时间戳的期望值与漂移判读。
 *     期望 MST = 上一周期 MST + 周期时长 × 间隔周期数；
 *     偏差 = 实测 − 期望；漂移 ppm = 偏差 / 期望增量 × 10⁶。
 *     为什么按 ppm 而不是按 ns 报：不同周期长度下同样的 ns 偏差含义完全不同，
 *     ppm 才是能跨周期比较、能与晶振指标对照的量（典型晶振 ±50 ppm）。
 *     本件只算期望与偏差，不做主站时钟调节量输出。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 IEC 61158 / IEC 61784 系列现场总线类型定义（Type 12 EtherCAT、Type 10 PROFINET、Type 3 PROFIBUS DP、Type 16 Sercos III、CPF 8 CC-Link）与 ETG.1000、PI 规范、CLPA 规范公开字段定义；只取规范常数与字段位宽，不复制第三方实现
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/DWORD/BYTE
 * 接口约定 (Contract)   : 时间戳与周期为 µs；间隔周期 ≥1；容差 µs
 * 轮次 (Round)          : AUTHOR-R147 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] fMstPrevUs     : REAL                   ｜ 上一周期 MST µs
// [IN  ] fCycleUs       : REAL                   ｜ 通信周期 µs
// [IN  ] nCyclesSince   : INT                    ｜ 间隔周期数
// [IN  ] fMstNowUs      : REAL                   ｜ 本周期实测 MST µs
// [IN  ] fTolUs         : REAL                   ｜ 允许偏差 µs
// [OUT ] fExpectUs      : REAL                   ｜ 期望 MST µs
// [OUT ] fDevUs         : REAL                   ｜ 偏差 µs
// [OUT ] fDriftPpm      : REAL                   ｜ 漂移 ppm
// [OUT ] bInTol         : BOOL                   ｜ 偏差在容差内
// [OUT ] bOk            : BOOL                   ｜ 输入在有效域内
// [LOC ] fSpanUs        : REAL                   ｜ 期望增量 µs
// 计算口径 / formula: expect = prev + cycle×n ；dev = now − expect ；ppm = dev/(cycle×n)×1e6
// 调用示例 / usage:
//   bV := FC_DL_Sercos3FrameMstCalc(fMstPrevUs := 1000000.0, fCycleUs := 250.0, nCyclesSince := 1,
//             fMstNowUs := 1000252.5, fTolUs := 1.0,
//             fExpectUs => fE, fDevUs => fD, fDriftPpm => fP, bInTol => bT, bOk => bOk);
//     // 期望 1000250；偏差 2.5 µs；漂移 10000 ppm → 超容差，晶振/同步异常
// 扫描周期 / scan:  每周期接收 MST 后一次；纯函数
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_Sercos3FrameMstCalc : BOOL
VAR_INPUT
    fMstPrevUs     : REAL                  ;  // 上一周期 MST µs / Previous cycle MST
    fCycleUs       : REAL                  ;  // 通信周期 µs / Cycle time in microseconds
    nCyclesSince   : INT                   ;  // 间隔周期数 / Cycles since the previous stamp
    fMstNowUs      : REAL                  ;  // 本周期实测 MST µs / Measured MST of this cycle
    fTolUs         : REAL                  ;  // 允许偏差 µs / Allowed deviation
END_VAR
VAR_OUTPUT
    fExpectUs      : REAL                  ;  // 期望 MST µs / Expected MST
    fDevUs         : REAL                  ;  // 偏差 µs / Deviation
    fDriftPpm      : REAL                  ;  // 漂移 ppm / Drift in parts per million
    bInTol         : BOOL                  ;  // 偏差在容差内 / Deviation within tolerance
    bOk            : BOOL                  ;  // 输入在有效域内 / Inputs inside the valid domain
END_VAR
VAR
    fSpanUs        : REAL                  ;  // 期望增量 µs / Expected span in microseconds
END_VAR
VAR CONSTANT
    DL_PPM               : REAL       := 1.0E6         ;  // ppm 换算系数 / Parts per million factor
    DL_CYC_MIN           : REAL       := 31.25         ;  // 最小通信周期 µs / Minimum cycle time
END_VAR

(* 段 0：出口预置 *)
FC_DL_Sercos3FrameMstCalc := FALSE;
bOk := FALSE; bInTol := FALSE;
fExpectUs := 0.0; fDevUs := 0.0; fDriftPpm := 0.0;
fSpanUs := 0.0;

(* 段 1：全域闸 *)
IF (fMstPrevUs < 0.0) OR (fMstPrevUs > 1.0E12) THEN RETURN; END_IF;     // 前值越界 / Previous stamp out of range
IF (fCycleUs < DL_CYC_MIN) OR (fCycleUs > 100000.0) THEN RETURN; END_IF; // 周期越界 / Cycle out of range
IF (nCyclesSince < 1) OR (nCyclesSince > 1000) THEN RETURN; END_IF;     // 间隔越界 / Span out of range
IF (fMstNowUs < 0.0) OR (fMstNowUs > 1.0E12) THEN RETURN; END_IF;       // 实测越界 / Measured out of range
IF (fTolUs < 0.0) OR (fTolUs > 1000.0) THEN RETURN; END_IF;             // 容差越界 / Tolerance out of range

(* 段 2：计算（fSpanUs 由周期≥31.25 与间隔≥1 保证为正） *)
fSpanUs := fCycleUs * INT_TO_REAL(nCyclesSince);                        // 期望增量 / Expected span
fExpectUs := fMstPrevUs + fSpanUs;                                      // 期望 MST / Expected MST
fDevUs := fMstNowUs - fExpectUs;                                        // 偏差 / Deviation
fDriftPpm := fDevUs / fSpanUs * DL_PPM;                                 // 漂移 ppm / Drift
bInTol := fDevUs <= fTolUs;
IF fDevUs < 0.0 THEN
    bInTol := (-fDevUs) <= fTolUs;                                      // 负偏差按绝对值判 / Absolute for negative deviation
END_IF;
bOk := TRUE;
FC_DL_Sercos3FrameMstCalc := bOk;

END_FUNCTION
