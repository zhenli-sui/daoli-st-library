(*==============================================================================
 * 组件名称 (Component)  : FC_DL_McAirSupplyBalance
 * 类型 (Type)           : FUNCTION（纯函数，无内部状态）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·机床（加工辅助设备与换刀/测量层）
 * 功能 (Function)       :
 *   车间多机共用气源平衡：由单机耗气、同时率、管网泄漏估算总需求，
 *   与空压机产气与储气罐缓冲比较，给出余量率与可用缓冲时间。
 *   多机同时换刀/吹屑的瞬时流量是稳态的数倍，只看铭牌总耗气会低估。

 * 溯源 (Origin)         : 道莅自研 · 依据 GB 50029 压缩空气站设计规范耗气量与同时率条款
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/INT/BOOL
 * 接口约定 (Contract)   : 机台数、单机耗气、同时率、泄漏率、空压机产气、储罐容积
 * 轮次 (Round)          : AUTHOR-R157 ｜ 版本 (Version) : 1.0.0
 *==============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] nMachines  : INT                    ｜ 用气机台数
// [IN  ] rNlPerMin  : REAL                   ｜ 单机额定耗气 [NL/min]
// [IN  ] rSimul     : REAL                   ｜ 同时率 [0.4~0.9]
// [IN  ] rLeakPct   : REAL                   ｜ 管网泄漏率 [%]，老厂常 15~25
// [IN  ] rSupplyNl  : REAL                   ｜ 空压机有效产气 [NL/min]
// [IN  ] rTankL     : REAL                   ｜ 储气罐容积 [L]
// [IN  ] rWorkBar   : REAL                   ｜ 工作压力 [bar]
// [IN  ] rMinBar    : REAL                   ｜ 最低允许压力 [bar]
// [OUT ] rDemandNl  : REAL                   ｜ 总需求 [NL/min]
// [OUT ] rMarginPct : REAL                   ｜ 余量率 [%]
// [OUT ] rBufferSec : REAL                   ｜ 断供后可用缓冲 [s]（-1 无）
// 计算口径 / formula:
//   需求 = 台数 × 单机 × 同时率 × (1 + 泄漏%)
//   余量率 = (供给 − 需求)/需求 × 100
//   缓冲 = 罐容积 × (工作 − 最低) / 1000 / (需求 − 供给) × 60（仅缺气时）
// 调用示例 / usage:
//   rM := FC_DL_McAirSupplyBalance(nMachines := 8, rNlPerMin := 180.0, rSimul := 0.6,
//           rLeakPct := 20.0, rSupplyNl := 1200.0, rTankL := 1000.0,
//           rWorkBar := 7.0, rMinBar := 5.0,
//           rDemandNl => rD, rMarginPct => rM, rBufferSec => rB);
//     // 需求 1036.8，余量 15.7%，不缺气
// 扫描周期 / scan: 每 5 min 或气源配置变更时一次
// 运行环境 / env: IEC 61131-3 标准 ST；零 GVL、零物理地址；CODESYS/TwinCAT/汇川/S7-1500 均可编译
// 测试状态 / test: 待执行（仅过静态编译闸，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_McAirSupplyBalance : REAL
VAR_INPUT
    nMachines  : INT;    // 机台数
    rNlPerMin  : REAL;   // 单机耗气 [NL/min]
    rSimul     : REAL;   // 同时率
    rLeakPct   : REAL;   // 泄漏率 [%]
    rSupplyNl  : REAL;   // 供给 [NL/min]
    rTankL     : REAL;   // 罐容积 [L]
    rWorkBar   : REAL;   // 工作压力 [bar]
    rMinBar    : REAL;   // 最低压力 [bar]
END_VAR
VAR_OUTPUT
    rDemandNl  : REAL;   // 总需求 [NL/min]
    rMarginPct : REAL;   // 余量率 [%]
    rBufferSec : REAL;   // 缓冲时间 [s]
END_VAR
VAR CONSTANT
    DL_PCT : REAL := 100.0;
    DL_L2M3: REAL := 0.001;
    DL_S60 : REAL := 60.0;
    DL_NEG : REAL := -1.0;
    DL_EPS : REAL := 0.0001;
END_VAR
VAR
    rGap : REAL;
END_VAR

rDemandNl := 0.0;
rMarginPct := 0.0;
rBufferSec := DL_NEG;

// 段 1｜总需求
rDemandNl := INT_TO_REAL(nMachines) * rNlPerMin * rSimul * (1.0 + rLeakPct / DL_PCT);

// 段 2｜余量率
IF rDemandNl > DL_EPS THEN
    rMarginPct := (rSupplyNl - rDemandNl) / rDemandNl * DL_PCT;
END_IF;

// 段 3｜缺气时的缓冲时间
rGap := rDemandNl - rSupplyNl;
IF rGap > DL_EPS AND rTankL > DL_EPS THEN
    rBufferSec := rTankL * DL_L2M3 * (rWorkBar - rMinBar) / rGap * DL_S60;
END_IF;
FC_DL_McAirSupplyBalance := rDemandNl;

END_FUNCTION
