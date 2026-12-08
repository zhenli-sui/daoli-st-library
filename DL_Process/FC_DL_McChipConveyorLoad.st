(*==============================================================================
 * 组件名称 (Component)  : FC_DL_McChipConveyorLoad
 * 类型 (Type)           : FUNCTION（纯函数，无内部状态）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·机床（加工辅助设备与换刀/测量层）
 * 功能 (Function)       :
 *   排屑器负载率与满箱预测：由金属去除率换算切屑体积流量，乘冷却液夹带系数
 *   得到实际输送负荷，与额定输送能力比较；同时按屑箱容量给出剩余可用时间。
 *   重切削时"排屑跟不上"比刀具磨损更常导致停机。

 * 溯源 (Origin)         : 道莅自研 · 依据 GB 5226.1 机床电气设备通用要求、机床排屑装置厂商额定输送量定义
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/INT/BOOL
 * 接口约定 (Contract)   : 去除率 cm³/min、材料密度 kg/dm³、额定 kg/min、夹带系数
 * 轮次 (Round)          : AUTHOR-R157 ｜ 版本 (Version) : 1.0.0
 *==============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] rMrrCm3Min  : REAL                  ｜ 金属去除率 [cm³/min]
// [IN  ] rDensity    : REAL                  ｜ 材料密度 [kg/dm³]（钢 7.85 铝 2.70）
// [IN  ] rRatedKgMin : REAL                  ｜ 排屑器额定输送 [kg/min]
// [IN  ] rCarryOver  : REAL                  ｜ 冷却液夹带系数 [1.2~2.0]
// [IN  ] rBinCapKg   : REAL                  ｜ 屑箱容量 [kg]
// [IN  ] rBinUsedKg  : REAL                  ｜ 已装 [kg]
// [OUT ] rLoadPct    : REAL                  ｜ 负载率 [%]
// [OUT ] rFullInMin  : REAL                  ｜ 距满箱时间 [min]（-1 = 不增长）
// [OUT ] bOverload   : BOOL                  ｜ TRUE = 负载率 > 85%
// 计算口径 / formula:
//   产屑率 kg/min = rMrrCm3Min × 1e-3 × rDensity × rCarryOver
//   负载率 = 产屑率 / rRatedKgMin × 100
//   满箱时间 = (容量 − 已装) / 产屑率
// 调用示例 / usage:
//   rL := FC_DL_McChipConveyorLoad(rMrrCm3Min := 320.0, rDensity := 7.85, rRatedKgMin := 12.0,
//           rCarryOver := 1.6, rBinCapKg := 200.0, rBinUsedKg := 80.0,
//           rLoadPct => rL, rFullInMin => rF, bOverload => bO);
//     // 产屑 4.02 kg/min → 负载 33.5%，约 30 min 满箱
// 扫描周期 / scan: 每 30 s 或每工序结束一次
// 运行环境 / env: IEC 61131-3 标准 ST；零 GVL、零物理地址；CODESYS/TwinCAT/汇川/S7-1500 均可编译
// 测试状态 / test: 待执行（仅过静态编译闸，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_McChipConveyorLoad : REAL
VAR_INPUT
    rMrrCm3Min  : REAL;   // 去除率 [cm^3/min]
    rDensity    : REAL;   // 密度 [kg/dm^3]
    rRatedKgMin : REAL;   // 额定输送 [kg/min]
    rCarryOver  : REAL;   // 夹带系数
    rBinCapKg   : REAL;   // 屑箱容量 [kg]
    rBinUsedKg  : REAL;   // 已装 [kg]
END_VAR
VAR_OUTPUT
    rLoadPct    : REAL;   // 负载率 [%]
    rFullInMin  : REAL;   // 满箱时间 [min]
    bOverload   : BOOL;   // 超载
END_VAR
VAR CONSTANT
    DL_DM3  : REAL := 0.001;
    DL_PCT  : REAL := 100.0;
    DL_LIM  : REAL := 85.0;
    DL_NEG  : REAL := -1.0;
    DL_EPS  : REAL := 0.0001;
END_VAR
VAR
    rRate   : REAL;
    rFree   : REAL;
END_VAR

rLoadPct := 0.0;
rFullInMin := DL_NEG;
bOverload := FALSE;

// 段 1｜产屑率
rRate := rMrrCm3Min * DL_DM3 * rDensity * rCarryOver;

// 段 2｜负载率
IF rRatedKgMin > DL_EPS THEN
    rLoadPct := rRate / rRatedKgMin * DL_PCT;
    IF rLoadPct > DL_LIM THEN
        bOverload := TRUE;
    END_IF;
END_IF;

// 段 3｜满箱预测
rFree := rBinCapKg - rBinUsedKg;
IF rFree > 0.0 AND rRate > DL_EPS THEN
    rFullInMin := rFree / rRate;
END_IF;
FC_DL_McChipConveyorLoad := rLoadPct;

END_FUNCTION
