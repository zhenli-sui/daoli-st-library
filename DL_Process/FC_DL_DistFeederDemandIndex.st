(*==============================================================================
 * 组件名称 (Component)  : FC_DL_DistFeederDemandIndex
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·配电·馈线监测
 * 功能 (Function)       :
 *   馈线负载率与视在功率：按 I/Ie 算负载率，按 √3·U·I 算视在功率，再乘功率因数得有功。
 *   为什么负载率用电流而不是功率：保护整定、电缆载流量、CT 变比都以电流为基准，
 *   用功率算会因电压波动与功率因数变化而漂移，现场对不上保护定值。
 *   剩余容量按额定视在功率减当前视在功率给，正值表示还能接多少负荷，
 *   这是新增设备报装时最先被问的数。
 *   负载率 >100% 判过载，但不判跳闸——短时过载在反时限曲线内是允许的，由保护决定。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据GB 50054（低压配电设计规范）、GB 50052（供配电系统设计规范）、GB/T 15544（三相交流系统短路电流计算，等同 IEC 60909）、DL/T 584（3~110 kV 电网继电保护装置运行整定）、GB/T 14549（公用电网谐波）、GB/T 12325（电能质量·供电电压偏差）、IEEE 1584（弧闪危险计算）、GB/T 19963（风电场接入）、DL/T 572（电力变压器运行规程）；GB 50054 第 3.2 节（导体载流量）、DL/T 572 第 5 章（变压器负载率）、GB/T 12325（电压偏差）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT
 * 接口约定 (Contract)   : 纯函数；额定电流或电压非正返回 FALSE；负载率上限钳到 200%
 * 轮次 (Round)          : AUTHOR-R148 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] fIrms_A       : REAL                     ｜ 实测相电流有效值 A
// [IN  ] fRated_A      : REAL                     ｜ 馈线额定电流 A（CT 一次值或电缆载流量）
// [IN  ] fU_kV         : REAL                     ｜ 线电压 kV
// [IN  ] fPf           : REAL                     ｜ 功率因数 0.5~1.0
// [OUT ] fLoadPct      : REAL                     ｜ 负载率 %
// [OUT ] fKva          : REAL                     ｜ 视在功率 kVA
// [OUT ] fKw           : REAL                     ｜ 有功功率 kW
// [OUT ] fMarginKva    : REAL                     ｜ 剩余容量 kVA（额定−当前）
// [OUT ] bOverload     : BOOL                     ｜ 负载率 >100%
// 计算口径 / formula: S=√3×U_kV×I_A；P=S×pf；load%=I/Ie×100；margin=Se−S
// 调用示例 / usage:
//   bOk := FC_DL_DistFeederDemandIndex(fIrms_A := 320.0, fRated_A := 400.0,
//            fU_kV := 0.4, fPf := 0.92, fLoadPct => fL, fKva => fS,
//            fKw => fP, fMarginKva => fM, bOverload => bO);
//   // 负载率 80%；S = 1.732×0.4×320 = 221.7 kVA；P = 204 kW；剩余 55.3 kVA
//   // 剩余 55.3 kVA 只能再接约 50 kW 负荷（留 10% 裕度），不是按 400−320=80 A 粗算
// 扫描周期 / scan:  每 1~5 s 调用一次；纯函数无状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_DistFeederDemandIndex : BOOL
VAR_INPUT
    fIrms_A        : REAL;
    fRated_A       : REAL;
    fU_kV          : REAL;
    fPf            : REAL;
END_VAR
VAR_OUTPUT
    fLoadPct       : REAL;
    fKva           : REAL;
    fKw            : REAL;
    fMarginKva     : REAL;
    bOverload      : BOOL;
END_VAR
VAR
    fS             : REAL;
    fSe            : REAL;
END_VAR
FC_DL_DistFeederDemandIndex := FALSE;
fLoadPct := 0.0; fKva := 0.0; fKw := 0.0; fMarginKva := 0.0; bOverload := FALSE;

// 段 1｜输入域
IF (fRated_A <= 0.0) OR (fIrms_A < 0.0) OR (fU_kV <= 0.0) THEN
    RETURN;
END_IF;
IF (fPf <= 0.0) OR (fPf > 1.0) THEN
    RETURN;
END_IF;

// 段 2｜负载率按电流（与保护整定同基准）
fLoadPct := fIrms_A / fRated_A * 100.0;
IF fLoadPct > 200.0 THEN
    fLoadPct := 200.0;
END_IF;

// 段 3｜视在/有功与剩余容量
fS := 1.7320508 * fU_kV * fIrms_A;
fKva := fS;
fKw := fS * fPf;
fSe := 1.7320508 * fU_kV * fRated_A;
fMarginKva := fSe - fS;

// 段 4｜过载标记（不判跳闸，反时限由保护决定）
IF fLoadPct > 100.0 THEN
    bOverload := TRUE;
END_IF;
FC_DL_DistFeederDemandIndex := TRUE;
END_FUNCTION
