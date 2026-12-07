(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PortAgvOpportunityCharge
 * 类型 (Type)           : FUNCTION（纯函数，无内部状态）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·港口集装箱码头（AGV 机会充电）
 * 功能 (Function)       :
 *   AGV 机会充电判定：任务间隙是否够充到下一个安全 SOC。判据不是"SOC 低就充"，
 *   而是"本次空闲时长 × 充电功率 ≥ 缺口电量"，否则充一半又走，反而损耗循环寿命。
 * 溯源 (Origin)         : 道莅自研 · 依据 <自动化集装箱码头 AGV 调度规范> 第 4 节电量管理 与 锂电池循环寿命曲线
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；纯 REAL 运算
 * 接口约定 (Contract)   : SOC %、功率 kW、容量 kWh、时间 min；安全下限与目标上限由电池厂给定
 * 轮次 (Round)          : AUTHOR-R156 ｜ 版本 (Version) : 1.0.0
 *==============================================================================*)
// 参数说明 / Parameter reference
//   rSocPct        当前 SOC [%]
//   rSocSafePct    安全下限 [%]（低于此值必须立即充）
//   rSocTargetPct  本次充电目标 [%]
//   rIdleMin       预计空闲时长 [min]
//   rChargeKw      充电功率 [kW]
//   rCapKwh        电池容量 [kWh]
//   rChargeEff     充电效率 [0~1]
// 计算口径 / formula:
//   dE_need = (target - soc)/100 × cap                    [kWh]
//   dE_can  = charge_kw × eff × idle/60                    [kWh]
//   判定 = (soc < safe) OR (dE_can >= dE_need)，且 soc < target
// 调用示例 / usage:
//   bGo := FC_DL_PortAgvOpportunityCharge(rSocPct := 42.0, rSocSafePct := 25.0,
//           rSocTargetPct := 90.0, rIdleMin := 12.0, rChargeKw := 60.0,
//           rCapKwh := 180.0, rChargeEff := 0.92, rChargeMin => rMin);
// 扫描周期 / 每 30 s（调度派单前复核）
// 运行环境 / env: CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；IEC 61131-3 标准 ST
// 测试状态 / test: 待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_PortAgvOpportunityCharge : BOOL
VAR_INPUT
    rSocPct       : REAL;  // 当前 SOC [%]
    rSocSafePct   : REAL;  // 安全下限 [%]
    rSocTargetPct : REAL;  // 目标 [%]
    rIdleMin      : REAL;  // 空闲时长 [min]
    rChargeKw     : REAL;  // 充电功率 [kW]
    rCapKwh       : REAL;  // 容量 [kWh]
    rChargeEff    : REAL;  // 效率
END_VAR
VAR_OUTPUT
    rChargeMin    : REAL;  // 充到目标所需 [min]
    rDeficitKwh   : REAL;  // 缺口电量 [kWh]
END_VAR
VAR CONSTANT
    DL_100  : REAL := 100.0;
    DL_60   : REAL := 60.0;
    DL_ZERO : REAL := 0.0001;
END_VAR
VAR
    bMust : BOOL;
END_VAR

// 段 1｜预置
rChargeMin := 0.0;
rDeficitKwh := 0.0;
bMust := FALSE;

// 段 2｜缺口与补电时间
IF rCapKwh > DL_ZERO THEN
    rDeficitKwh := (rSocTargetPct - rSocPct) / DL_100 * rCapKwh;
    IF (rDeficitKwh > DL_ZERO) AND (rChargeKw > DL_ZERO) AND (rChargeEff > DL_ZERO) THEN
        rChargeMin := rDeficitKwh / (rChargeKw * rChargeEff) * DL_60;
    END_IF;
END_IF;

// 段 3｜安全下限触发立即充
IF rSocPct < rSocSafePct THEN
    bMust := TRUE;
END_IF;

// 段 4｜机会充：空闲够、且未到目标
FC_DL_PortAgvOpportunityCharge := bMust OR ((rSocPct < rSocTargetPct) AND (rIdleMin >= rChargeMin) AND (rChargeMin > DL_ZERO));
END_FUNCTION
