(*==============================================================================
 * 组件名称 (Component)  : FC_DL_DistLoadPeakForecastCalc
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·配电与变电所（最大需量预测）
 * 功能 (Function)       :
 *   本月最大需量的在线预测与超容预警：用指数平滑把最近 15 分钟需量折算成趋势值，
 *   再按剩余天数外推月峰值，与申报需量对比给出还需削多少。
 *   为什么盯 15 分钟需量：需量电费按「月最大 15 分钟平均功率」收，不是按电量收；
 *   一次 20 分钟的集中启动（几台大电机同时起）就能把整月的需量抬高 300 kW，
 *   而这 300 kW 会按整月收费。预警的价值就是提前 5 分钟把非关键负载停掉。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 GB/T 12325 与两部制电价执行口径
 *                         （最大需量按月计收、15 min 滑差窗口）、《供电营业规则》需量
 *                         申报与超容处理、ISO 50006 能源绩效（需量与基线比较）；
 *                         预测模型为一阶指数平滑，属工程常用口径
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；纯 REAL 运算
 * 接口约定 (Contract)   : 需量单位 kW；rAlpha 为平滑系数（0.1~0.3，越大越跟手）；
 *                         剩余天数从当月剩余日历天数取；增长率由近期趋势折算 kW/天；
 *                         输出仅作预警，申报需量与超容处罚以供电方计量为准
 * 轮次 (Round)          : AUTHOR-R155 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// 计算口径 / formula:
//   f_t  = α·D_now + (1-α)·f_{t-1}            平滑后的需量趋势 [kW]
//   peak = max(D_peakMonth, f_t + g·days)     月峰值外推
//   need = peak - D_declared                  超申报量（正=需削峰）
// 调用示例 / usage:
//   rF := FC_DL_DistLoadPeakForecastCalc(rDemandNowKw := 1180.0, rDemandTrendKw := 1120.0,
//           rPeakMonthKw := 1260.0, rAlpha := 0.2, rGrowthKwPerDay := 6.0,
//           nDaysLeft := 9, rDeclaredKw := 1200.0, rForecastKw => rFt,
//           rPeakProjKw => rPk, rExceedKw => rEx, bWarn => bW);
// 扫描周期 / 15 min（与需量计量窗口一致；也可 1 min 调用、由外部给窗口值）
// 运行环境 / env: CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；IEC 61131-3 标准 ST
// 测试状态 / test: 待执行（仅过静态编译闸）
// -----------------------------------------------------------------------------
FUNCTION FC_DL_DistLoadPeakForecastCalc : REAL
VAR_INPUT
    rDemandNowKw     : REAL;  // 当前窗口需量 [kW]
    rDemandTrendKw   : REAL;  // 上一轮平滑值 [kW]
    rPeakMonthKw     : REAL;  // 本月已出现最大需量 [kW]
    rAlpha           : REAL;  // 平滑系数 0~1
    rGrowthKwPerDay  : REAL;  // 日均增长 [kW/天]
    nDaysLeft        : INT;   // 当月剩余天数
    rDeclaredKw      : REAL;  // 申报需量 [kW]
END_VAR
VAR_OUTPUT
    rForecastKw  : REAL;  // 平滑后需量 [kW]（回写给 rDemandTrendKw）
    rPeakProjKw  : REAL;  // 月末峰值外推 [kW]
    rExceedKw    : REAL;  // 超申报量 [kW]，正=需削峰
    bWarn        : BOOL;  // TRUE = 预计超申报 3% 以上
END_VAR
VAR CONSTANT
    DL_ONE   : REAL := 1.0;
    DL_103   : REAL := 1.03;
    DL_EPS   : REAL := 0.0001;
END_VAR
VAR
    rA    : REAL;
    rProj : REAL;
    rDays : REAL;
END_VAR

// 段 1｜预置
rForecastKw := 0.0;
rPeakProjKw := 0.0;
rExceedKw := 0.0;
bWarn := FALSE;

// 段 2｜指数平滑（α 钳位，异常值不放大）
rA := LIMIT(0.0, rAlpha, DL_ONE);
rForecastKw := rA * rDemandNowKw + (DL_ONE - rA) * rDemandTrendKw;

// 段 3｜月峰值外推（取「已出现峰值」与「趋势+剩余增长」的较大者）
rDays := INT_TO_REAL(nDaysLeft);
IF rDays < 0.0 THEN
    rDays := 0.0;
END_IF;
rProj := rForecastKw + rGrowthKwPerDay * rDays;
IF rProj < rPeakMonthKw THEN
    rProj := rPeakMonthKw;
END_IF;
rPeakProjKw := rProj;

// 段 4｜超申报判断（3% 容差，避免噪声天天报警）
rExceedKw := rPeakProjKw - rDeclaredKw;
IF rDeclaredKw > DL_EPS THEN
    bWarn := rPeakProjKw > (rDeclaredKw * DL_103);
END_IF;

FC_DL_DistLoadPeakForecastCalc := rPeakProjKw;
END_FUNCTION
