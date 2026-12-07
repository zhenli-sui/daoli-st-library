(*==============================================================================
 * 组件名称 (Component)  : FC_DL_HydrocycloneFeedPressureCalc
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·选矿工艺
 * 功能 (Function)       :
 *   旋流器给矿压力与流量关系（Q=Kq·sqrt(ΔP)）：
 *      旋流器是"压力驱动"设备，流量与压差平方根成正比（孔口出流特性）。
 *      由此可做两件事：① 由目标流量反算所需压力；② 由实测压力与流量反推 Kq 的漂移，
 *      判断"沉砂口/溢流口是否磨损变径"——Kq 变大通常意味着嘴子磨损、分级效率正在恶化。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据《选矿学》（浮选/磁选/磨矿分级章）、GB/T 25952（硫化铜矿石浮选试验）、DZ/T 0199（磁铁矿可选性试验）、Krebs/Plitt 旋流器经验式、《矿浆管道输送设计手册》（Durand 临界流速）、GB 50863（尾矿设施设计规范）、ISO 9276（粒度分析表述）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/DWORD/BYTE
 * 接口约定 (Contract)   : 流量系数 Kq（m³/h per sqrt(kPa)）、目标流量 m³/h、实测压力 kPa、泵余量 kPa
 * 轮次 (Round)          : AUTHOR-R151 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] fKqFactor        : REAL                       ｜ 流量系数 Kq
// [IN  ] fTargetFlowM3h   : REAL                       ｜ 目标流量 m³/h
// [IN  ] fMeasPressKpa    : REAL                       ｜ 实测给矿压力 kPa
// [IN  ] fPumpMarginKpa   : REAL                       ｜ 泵可用余量 kPa
// [OUT ] fPressNeedKpa    : REAL                       ｜ 所需给矿压力 kPa
// [OUT ] fKqEst           : REAL                       ｜ 反算流量系数
// [OUT ] bNoMargin        : BOOL                       ｜ 泵余量不足
// [OUT ] bNozzleWorn      : BOOL                       ｜ 嘴子磨损（Kq_est 偏大 15%）
// [LOC ] nRatio           : REAL                       ｜ 流量比 Q/Kq
// 计算口径 / formula: ΔP=(Q/Kq)²；Kq_est=Q/sqrt(P)；磨损判据 Kq_est>1.15·Kq
// 调用示例 / usage:
//   bOk := FC_DL_HydrocycloneFeedPressureCalc(fKqFactor := 18.0, fTargetFlowM3h := 200.0,
//           fMeasPressKpa := 120.0, fPumpMarginKpa := 400.0, fPressNeedKpa => fP,
//           fKqEst => fKe, bNozzleWorn => bW);
//   // 期望输出: fP=123.5 fKe=18.26 bW=False
// 扫描周期 / scan:  工艺参数或矿种切换时一次；纯函数无状态，可放 500 ms ~ 1 s 任务周期
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关，REAL 单精度足够
// 测试状态 / test:  待执行（仅过静态编译闸与示例联合编译，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_HydrocycloneFeedPressureCalc : BOOL
VAR_INPUT
    fKqFactor        : REAL                      ;  // 流量系数 Kq / Flow coefficient
    fTargetFlowM3h   : REAL                      ;  // 目标流量 m³/h / Target flow
    fMeasPressKpa    : REAL                      ;  // 实测给矿压力 kPa / Measured pressure
    fPumpMarginKpa   : REAL                      ;  // 泵可用余量 kPa / Available pump margin
END_VAR
VAR_OUTPUT
    fPressNeedKpa    : REAL                      ;  // 所需给矿压力 kPa / Required pressure
    fKqEst           : REAL                      ;  // 反算流量系数 / Estimated Kq
    bNoMargin        : BOOL                      ;  // 泵余量不足 / Insufficient margin
    bNozzleWorn      : BOOL                      ;  // 嘴子磨损（Kq_est 偏大 15%） / Nozzle worn
END_VAR
VAR
    nRatio           : REAL                      ;  // 流量比 Q/Kq / Flow ratio
END_VAR

IF (fKqFactor <= 0.0) OR (fTargetFlowM3h <= 0.0) THEN
    fPressNeedKpa := 0.0; fKqEst := 0.0; bNoMargin := TRUE; bNozzleWorn := FALSE;
    FC_DL_HydrocycloneFeedPressureCalc := FALSE;
    RETURN;
END_IF;

nRatio := fTargetFlowM3h / fKqFactor;
fPressNeedKpa := nRatio * nRatio;

IF fMeasPressKpa > 0.0 THEN
    fKqEst := fTargetFlowM3h / SQRT(fMeasPressKpa);
ELSE
    fKqEst := 0.0;
END_IF;

bNoMargin   := (fPumpMarginKpa > 0.0) AND (fPressNeedKpa > fPumpMarginKpa);
bNozzleWorn := fKqEst > 1.15 * fKqFactor;

FC_DL_HydrocycloneFeedPressureCalc := (bNoMargin = FALSE) AND (bNozzleWorn = FALSE);

END_FUNCTION
