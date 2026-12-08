(*==============================================================================
 * 组件名称 (Component)  : FC_DL_McToolBreakPowerDrop
 * 类型 (Type)           : FUNCTION（纯函数，无内部状态）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·机床（加工辅助设备与换刀/测量层）
 * 功能 (Function)       :
 *   刀具破损的主轴功率突降识别：以稳定切削段功率为基准，当前功率相对基准
 *   跌落超过给定比例、且持续计数达到门槛，才置可疑。单纯"功率低"不算——
 *   空行程功率本来就低，所以要带负载门限与持续计数双重条件。

 * 溯源 (Origin)         : 道莅自研 · 依据 机床切削监控通用判据（主轴功率相对跌落法）、GB/T 17421.1 机床检验通则
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/INT/BOOL
 * 接口约定 (Contract)   : 当前功率、基准功率、跌落比例、持续计数门槛、负载门限
 * 轮次 (Round)          : AUTHOR-R157 ｜ 版本 (Version) : 1.0.0
 *==============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] rPowerNow  : REAL                   ｜ 当前主轴功率 [kW]
// [IN  ] rPowerRef  : REAL                   ｜ 稳定切削基准功率 [kW]
// [IN  ] rDropRatio : REAL                   ｜ 跌落判定比例 [0.2~0.5]
// [IN  ] nHoldNeed  : INT                    ｜ 持续扫描数门槛
// [IN  ] rLoadFloor : REAL                   ｜ 基准负载门限 [kW]（低于此不做判断）
// [IN  ] nHoldNow   : INT                    ｜ 上一周期的累计计数（由上层保持）
// [OUT ] rDropPct   : REAL                   ｜ 跌落百分比 [%]
// [OUT ] nHoldOut   : INT                    ｜ 更新后的累计计数
// [OUT ] bSuspect   : BOOL                   ｜ TRUE = 判定刀具疑似破损
// 计算口径 / formula:
//   跌落% = (基准 − 当前)/基准 × 100（负值即功率反升，不计）
//   条件：基准 ≥ 门限 且 跌落% ≥ 比例×100 → 计数 +1；否则清零
//   判定：计数 ≥ 门槛
// 调用示例 / usage:
//   bS := FC_DL_McToolBreakPowerDrop(rPowerNow := 1.6, rPowerRef := 4.2, rDropRatio := 0.35,
//           nHoldNeed := 5, rLoadFloor := 2.0, nHoldNow := 4,
//           rDropPct => rP, nHoldOut => nH, bSuspect => bS);
//     // 跌落 61.9% ≥ 35%，计数到 5 → 判定破损
// 扫描周期 / scan: 每 20 ms（切削段）
// 运行环境 / env: IEC 61131-3 标准 ST；零 GVL、零物理地址；CODESYS/TwinCAT/汇川/S7-1500 均可编译
// 测试状态 / test: 待执行（仅过静态编译闸，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_McToolBreakPowerDrop : REAL
VAR_INPUT
    rPowerNow  : REAL;   // 当前功率 [kW]
    rPowerRef  : REAL;   // 基准功率 [kW]
    rDropRatio : REAL;   // 跌落比例
    nHoldNeed  : INT;    // 计数门槛
    rLoadFloor : REAL;   // 负载门限 [kW]
    nHoldNow   : INT;    // 上周期计数
END_VAR
VAR_OUTPUT
    rDropPct   : REAL;   // 跌落 [%]
    nHoldOut   : INT;    // 更新计数
    bSuspect   : BOOL;   // 可疑破损
END_VAR
VAR CONSTANT
    DL_PCT : REAL := 100.0;
    DL_EPS : REAL := 0.0001;
END_VAR
VAR
    rLimit : REAL;
END_VAR

rDropPct := 0.0;
nHoldOut := 0;
bSuspect := FALSE;

// 段 1｜跌落百分比
IF rPowerRef > DL_EPS THEN
    rDropPct := (rPowerRef - rPowerNow) / rPowerRef * DL_PCT;
END_IF;

// 段 2｜双条件计数
rLimit := rDropRatio * DL_PCT;
IF rPowerRef >= rLoadFloor AND rDropPct >= rLimit AND nHoldNow >= 0 THEN
    nHoldOut := nHoldNow + 1;
ELSE
    nHoldOut := 0;
END_IF;

// 段 3｜判定
IF nHoldOut >= nHoldNeed AND nHoldNeed > 0 THEN
    bSuspect := TRUE;
END_IF;
FC_DL_McToolBreakPowerDrop := rDropPct;

END_FUNCTION
