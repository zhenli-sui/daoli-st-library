(*==============================================================================
 * 组件名称 (Component)  : FC_DL_RobotChangeoverBatchSize
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·机器人上下料
 * 功能 (Function)       :
 *   换型时间与上下料批量经济量：
 *      经济批量 Q* = √(2·D·S/H)，S = 换型分钟/60×单位持有成本（机会成本近似），H = 单位持有成本；
 *      换型占比 = 换型时间/(换型时间 + 批量/产能)。
 *      为什么要算这个：上下料工位换型 30~60 min，批量太小时换型损失吃掉 15% 产能；
 *      但批量太大又压库存，EOQ 是把两者折成同一量纲的唯一简单口径。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 ISO 10218-1/-2（工业机器人安全）、ISO/TS 15066（协作机器人）、ISO 9283（机器人性能试验）、VDI 2860（机器人工位节拍）、FANUC/ABB 应用手册上下料章节；公式形式件内注明，常数取公开规范值
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/DWORD/BYTE
 * 接口约定 (Contract)   : 换型分钟、产能 件/h、单位持有成本 元/(件·h)、日需求 件/d
 * 轮次 (Round)          : AUTHOR-R149 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] fSetupMin      : REAL                       ｜ 换型时间 min
// [IN  ] fRunRatePerH   : REAL                       ｜ 产能 件/h
// [IN  ] fHoldCostPerH  : REAL                       ｜ 单位持有成本 元/(件·h)
// [IN  ] fDemandPerDay  : REAL                       ｜ 日需求 件/d
// [OUT ] fBatchUnits    : REAL                       ｜ 经济批量 件
// [OUT ] fSetupSharePct : REAL                       ｜ 换型时间占比 %
// [OUT ] fSetupCost     : REAL                       ｜ 单次换型成本 元
// [OUT ] bOk            : BOOL                       ｜ 输入在有效域内
// [LOC ] fRad           : REAL                       ｜ 根号内中间量
// [LOC ] fRunMin        : REAL                       ｜ 批量生产时间 min
// 计算口径 / formula: S=(t_setup/60)·H；Q*=√(2DS/H)；share=t_setup/(t_setup+Q/rate·60)
// 调用示例 / usage:
//   bV := FC_DL_RobotChangeoverBatchSize(fSetupMin := 45.0, fRunRatePerH := 120.0,
//                 fHoldCostPerH := 2.0, fDemandPerDay := 1000.0,
//                 fBatchUnits => fQ, fSetupSharePct => fS, bOk => bOk);
//         // S=1.5 元/件；Q*≈39 件；换型占比 ≈ 84%（提示批量过小或换型过长）
// 扫描周期 / scan:  换型/示教或节拍仿真时一次；纯函数无状态，可放 100 ms 任务周期
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_RobotChangeoverBatchSize : BOOL
VAR_INPUT
    fSetupMin      : REAL                      ;  // 换型时间 min / Changeover time
    fRunRatePerH   : REAL                      ;  // 产能 件/h / Production rate
    fHoldCostPerH  : REAL                      ;  // 单位持有成本 元/(件·h) / Holding cost per unit-hour
    fDemandPerDay  : REAL                      ;  // 日需求 件/d / Daily demand
END_VAR
VAR_OUTPUT
    fBatchUnits    : REAL                      ;  // 经济批量 件 / Economic batch size
    fSetupSharePct : REAL                      ;  // 换型时间占比 % / Setup time share
    fSetupCost     : REAL                      ;  // 单次换型成本 元 / Setup cost per changeover
    bOk            : BOOL                      ;  // 输入在有效域内 / Inputs inside the valid domain
END_VAR
VAR
    fRad           : REAL                      ;  // 根号内中间量 / Radicand
    fRunMin        : REAL                      ;  // 批量生产时间 min / Run time for the batch
END_VAR
VAR CONSTANT
    DL_CB_MIN_PER_H      : REAL       := 60.0          ;  // 分钟/小时 / Minutes per hour
END_VAR

(* 段 0：出口预置 *)
FC_DL_RobotChangeoverBatchSize := FALSE;
bOk := FALSE;
fBatchUnits := 0.0; fSetupSharePct := 0.0; fSetupCost := 0.0;

(* 段 1：全域闸 *)
IF (fSetupMin < 1.0) OR (fSetupMin > 600.0) THEN RETURN; END_IF;       // 换型越界 / Setup out of range
IF (fRunRatePerH < 1.0) OR (fRunRatePerH > 20000.0) THEN RETURN; END_IF; // 产能越界 / Rate out of range
IF (fHoldCostPerH < 0.01) OR (fHoldCostPerH > 1000.0) THEN RETURN; END_IF; // 持有成本越界 / Holding cost out of range
IF (fDemandPerDay < 1.0) OR (fDemandPerDay > 200000.0) THEN RETURN; END_IF; // 需求越界 / Demand out of range

(* 段 2：换型成本与经济批量 *)
fSetupCost := fSetupMin / DL_CB_MIN_PER_H * fHoldCostPerH;
fRad := 2.0 * fDemandPerDay * fSetupCost / fHoldCostPerH;
IF fRad < 0.0 THEN RETURN; END_IF;                                     // 负根号保护 / Negative radicand
fBatchUnits := SQRT(fRad);
IF fBatchUnits < 1.0 THEN fBatchUnits := 1.0; END_IF;                  // 至少 1 件 / At least one

(* 段 3：换型占比 *)
fRunMin := fBatchUnits / fRunRatePerH * DL_CB_MIN_PER_H;
IF (fSetupMin + fRunMin) > 0.0 THEN
    fSetupSharePct := fSetupMin / (fSetupMin + fRunMin) * 100.0;
END_IF;

bOk := TRUE;
FC_DL_RobotChangeoverBatchSize := bOk;

END_FUNCTION
