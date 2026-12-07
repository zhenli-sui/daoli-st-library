(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SimLineAvailabilityFlow
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_Device ｜ 桶 B8 设备工艺测试仿真（可用率流量）
 * 功能 (Function)       : 由 MTBF/MTTR 折算稳态可用率与产能折减。可用率 =
 *                         MTBF/(MTBF+MTTR)；再按可用率折减理论节拍得有效产能。串行
 *                         两台设备时可用率相乘——这是仿真里最容易被漏掉的：只看单机
 *                         95% 会低估整线损失，两台串联即降到 90%。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 IEC 60300-3-1 可靠性与维修性
 *                         指标定义、串联系统可用率相乘原理；实现独立。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；纯四则运算。
 * 接口约定 (Contract)   : MTBF/MTTR 单位 h，节拍 s；可用率为百分数。
 * 轮次 (Round)          : AUTHOR-R133 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] rMtbfH     : REAL ｜ 平均无故障时间 h
// [IN   ] rMttrH     : REAL ｜ 平均修复时间 h
// [IN   ] rCtS       : REAL ｜ 理论节拍 s
// [IN   ] nSeries    : INT  ｜ 串联台数（≥1）
// [OUT  ] rAvailPct  : REAL ｜ 单机可用率 %
// [OUT  ] rLinePct   : REAL ｜ 串联整线可用率 %
// [OUT  ] rEffCtS    : REAL ｜ 有效节拍 s（按单机可用率折算）
// [OUT  ] rEffPcsH   : REAL ｜ 有效产能 pcs/h
// [OUT  ] bBad       : BOOL ｜ 入参非法
// [RET  ] 单机可用率 : REAL ｜ %，非法时返回 -1.0
// 计算口径 / formula: A=MTBF/(MTBF+MTTR)；整线=A^N（独立失效假设）；
//                     有效节拍=节拍/A；有效产能=3600/有效节拍
// 调用示例 / usage:
//   rA := FC_DL_SimLineAvailabilityFlow(rMtbfH := 320.0, rMttrH := 8.0, rCtS := 45.0,
//           nSeries := 3, rAvailPct => rA, rLinePct => rL, rEffCtS => rE,
//           rEffPcsH => rH, bBad => bB);
// 扫描周期 / 事件触发（设备台账更新时重算）
// 运行环境 / env:   IEC 61131-3 标准 ST；串联假设失效相互独立，共因失效须另做修正
// 测试状态 / test:  待执行（仅过静态编译闸，未做运行期核对）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_SimLineAvailabilityFlow : REAL
VAR_INPUT
    rMtbfH  : REAL;   // MTBF [h] / Mean time between failures [h]
    rMttrH  : REAL;   // MTTR [h] / Mean time to repair [h]
    rCtS    : REAL;   // 理论节拍 [s] / Ideal cycle time [s]
    nSeries : INT;    // 串联台数 [-]/ Series count [-]
END_VAR
VAR_OUTPUT
    rAvailPct : REAL;   // 单机可用率 [%] / Single availability [%]
    rLinePct  : REAL;   // 整线可用率 [%] / Line availability [%]
    rEffCtS   : REAL;   // 有效节拍 [s] / Effective cycle time [s]
    rEffPcsH  : REAL;   // 有效产能 [pcs/h] / Effective throughput [pcs/h]
    bBad      : BOOL;   // 入参非法 / Bad input
END_VAR
VAR
    rA      : REAL;   // 单机可用率 0~1 / Single availability as fraction
    rPow    : REAL;   // 幂结果 / Power result
    k       : INT;    // 游标 / Cursor
END_VAR
VAR CONSTANT
    DL_BIG : REAL := 1.0E12;
    DL_EPS : REAL := 1.0E-6;
END_VAR

// 段 1｜预置
FC_DL_SimLineAvailabilityFlow := -1.0;
rAvailPct := 0.0;
rLinePct := 0.0;
rEffCtS := 0.0;
rEffPcsH := 0.0;
bBad := FALSE;
rA := 0.0;
rPow := 1.0;

// 段 2｜非有限拦截
IF NOT (rMtbfH > -DL_BIG AND rMtbfH < DL_BIG)
   OR NOT (rMttrH > -DL_BIG AND rMttrH < DL_BIG)
   OR NOT (rCtS > -DL_BIG AND rCtS < DL_BIG) THEN
    bBad := TRUE;
    RETURN;
END_IF;

// 段 3｜域闸：MTBF 须正（分母），MTTR 非负，节拍正，串联台数 ≥1
IF rMtbfH <= DL_EPS OR rCtS <= DL_EPS OR rMttrH < 0.0 OR nSeries < 1 THEN
    bBad := TRUE;
    RETURN;
END_IF;

// 段 4｜单机可用率
rA := rMtbfH / (rMtbfH + rMttrH);
rAvailPct := rA * 100.0;
IF rA <= 0.0 OR rA > 1.0 THEN
    bBad := TRUE;   // 修时间非负时 A 必在 (0,1]，越界说明入参被改写
    RETURN;
END_IF;

// 段 5｜串联整线：用连乘代替 EXPT，避免整数指数在部分平台走 REAL 幂的误差
FOR k := 1 TO nSeries DO
    rPow := rPow * rA;
END_FOR;
rLinePct := rPow * 100.0;

// 段 6｜有效节拍与产能：节拍 / 可用率（损失摊进节拍，而非缩短节拍）
rEffCtS := rCtS / rA;
rEffPcsH := 3600.0 / rEffCtS;

FC_DL_SimLineAvailabilityFlow := rAvailPct;
END_FUNCTION
