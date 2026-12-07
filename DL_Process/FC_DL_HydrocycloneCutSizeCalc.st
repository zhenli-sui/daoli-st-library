(*==============================================================================
 * 组件名称 (Component)  : FC_DL_HydrocycloneCutSizeCalc
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·选矿工艺
 * 功能 (Function)       :
 *   水力旋流器分离粒径 d50 估算（设备特征系数式）：
 *      d50 = Kc·sqrt(D_cy)·Q^(−0.35)，Kc 由同一台旋流器的标定数据回归得到。
 *      指数 −0.35 反映"流量越大、停留越短"的粗化趋势；直径项开方反映离心半径的影响。
 *      工程判据：分级作业 d50 应与球磨排矿 P80 匹配，d50 明显偏粗说明"返砂循环量上升"，
 *      偏细则"合格粒级被过度磨细"（过磨），两者都直接体现在比电耗上。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据《选矿学》（浮选/磁选/磨矿分级章）、GB/T 25952（硫化铜矿石浮选试验）、DZ/T 0199（磁铁矿可选性试验）、Krebs/Plitt 旋流器经验式、《矿浆管道输送设计手册》（Durand 临界流速）、GB 50863（尾矿设施设计规范）、ISO 9276（粒度分析表述）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/DWORD/BYTE
 * 接口约定 (Contract)   : 旋流器直径 mm、给矿体积流量 m³/h、设备特征系数 Kc（标定值）
 * 轮次 (Round)          : AUTHOR-R151 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] fCycloneDiaMm    : REAL                       ｜ 旋流器公称直径 mm
// [IN  ] fFeedFlowM3h     : REAL                       ｜ 给矿体积流量 m³/h
// [IN  ] fKcFactor        : REAL                       ｜ 特征系数（标定）
// [IN  ] fTargetD50Um     : REAL                       ｜ 目标分离粒径 μm
// [OUT ] fD50Um           : REAL                       ｜ 分离粒径 d50 μm
// [OUT ] fDevPct          : REAL                       ｜ 相对目标偏差 %
// [OUT ] bTooCoarse       : BOOL                       ｜ 偏粗（超目标 20%）
// [OUT ] bTooFine         : BOOL                       ｜ 偏细（低目标 20%）
// 计算口径 / formula: d50=Kc·sqrt(D)·Q^(-0.35)；Kc 用标定 d50 反解后固化
// 调用示例 / usage:
//   bOk := FC_DL_HydrocycloneCutSizeCalc(fCycloneDiaMm := 500.0, fFeedFlowM3h := 180.0,
//           fKcFactor := 20.0, fTargetD50Um := 70.0, fD50Um => fD50, fDevPct => fD);
//   // 期望输出: fD50=72.64 fD=3.8
// 扫描周期 / scan:  工艺参数或矿种切换时一次；纯函数无状态，可放 500 ms ~ 1 s 任务周期
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关，REAL 单精度足够
// 测试状态 / test:  待执行（仅过静态编译闸与示例联合编译，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_HydrocycloneCutSizeCalc : BOOL
VAR_INPUT
    fCycloneDiaMm    : REAL                      ;  // 旋流器公称直径 mm / Cyclone diameter
    fFeedFlowM3h     : REAL                      ;  // 给矿体积流量 m³/h / Feed volume flow
    fKcFactor        : REAL                      ;  // 特征系数（标定） / Calibrated coefficient
    fTargetD50Um     : REAL                      ;  // 目标分离粒径 μm / Target cut size
END_VAR
VAR_OUTPUT
    fD50Um           : REAL                      ;  // 分离粒径 d50 μm / Cut size d50
    fDevPct          : REAL                      ;  // 相对目标偏差 % / Deviation from target
    bTooCoarse       : BOOL                      ;  // 偏粗（超目标 20%） / Too coarse
    bTooFine         : BOOL                      ;  // 偏细（低目标 20%） / Too fine
END_VAR

IF (fCycloneDiaMm <= 0.0) OR (fFeedFlowM3h <= 0.0) OR (fKcFactor <= 0.0) THEN
    fD50Um := 0.0; fDevPct := 0.0; bTooCoarse := FALSE; bTooFine := FALSE;
    FC_DL_HydrocycloneCutSizeCalc := FALSE;
    RETURN;
END_IF;

fD50Um := fKcFactor * SQRT(fCycloneDiaMm) * EXP(-0.35 * LN(fFeedFlowM3h));

IF fTargetD50Um > 0.0 THEN
    fDevPct := (fD50Um - fTargetD50Um) / fTargetD50Um * 100.0;
    bTooCoarse := fDevPct > 20.0;
    bTooFine   := fDevPct < -20.0;
ELSE
    fDevPct := 0.0; bTooCoarse := FALSE; bTooFine := FALSE;
END_IF;

FC_DL_HydrocycloneCutSizeCalc := (bTooCoarse = FALSE) AND (bTooFine = FALSE);

END_FUNCTION
