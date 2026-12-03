(*==============================================================================
 * 组件名称 (Component)  : FC_DL_AtsDeadBusDetect
 * 类型 (Type)           : FC（母线失压 / 单相断线 / 欠压三分级判据）
 * 目录 (Category)       : DL_Process
 * 功能 (Function)       : 由三相电压与额定值给出三种不同的异常判定：
 *                         全相失压（真停电，应启动备自投）、单相或两相跌落（多为
 *                         熔断器熔断或断线，盲目切换会把故障带到备用电源）、
 *                         欠压（电压凹陷，需延时确认而非立即动作）。
 *                         现场价值：把「失压」和「缺相」分开，是避免把一次熔断器
 *                         故障扩大成两路电源同时异常的关键。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 GB/T 12325（电能质量·供电电压
 *                         偏差）与 DL/T 5153（厂用电备自投启动判据）关于失压/欠压
 *                         门槛与负序/不平衡度的规定独立实现；未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500 直接可用；纯代数。
 * 接口约定 (Contract)   : 判据为瞬时值，延时确认由上层（FB_DL_AtsAutoTransferSeq）负责；
 *                         输入为线电压有效值（同一口径），额定值必须 >0。
 * 轮次 (Round)          : AUTHOR-R125 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] rUa      : REAL ｜ A 相（或 AB 线）电压
// [IN   ] rUb      : REAL ｜ B 相电压
// [IN   ] rUc      : REAL ｜ C 相电压
// [IN   ] rRated   : REAL ｜ 额定电压（与输入同单位）
// [IN   ] rDeadPct : REAL ｜ 失压门槛（占额定百分比，如 25 表示 <25% 判失压）
// [IN   ] rLowPct  : REAL ｜ 欠压门槛（如 90 表示 <90% 判欠压）
// [OUT  ] bDead        : BOOL ｜ 三相均低于失压门槛
// [OUT  ] bPhaseLoss   : BOOL ｜ 至少一相低于失压门槛、且有相仍高于欠压门槛
// [OUT  ] bLowVolt     : BOOL ｜ 存在低于欠压门槛但未达失压的相
// [OUT  ] rMinPct      : REAL ｜ 最低相电压占额定百分比
// [OUT  ] rMaxPct      : REAL ｜ 最高相电压占额定百分比
// [OUT  ] rImbalancePct: REAL ｜ 不平衡度 =(最大−最小)/平均×100
// [OUT  ] bBadParam    : BOOL ｜ 额定值或门槛非法
// 计算口径 / formula: pct = U/Ur×100；imbalance = (Umax−Umin)/((Umax+Umin)/2)×100
// 调用示例 / usage: FC_DL_AtsDeadBusDetect(rUa := rUA, rUb := rUB, rUc := rUC,
//   rRated := 400.0, rDeadPct := 25.0, rLowPct := 90.0, bDead => bDead,
//   bPhaseLoss => bPL, bLowVolt => bLV, rMinPct => rMin, rMaxPct => rMax,
//   rImbalancePct => rImb, bBadParam => bBad);
//   IF bPL THEN 报警并闭锁备自投 ELSIF bDead THEN 允许备自投 END_IF
// 扫描周期 / scan:    FUNCTION 无状态；保护任务每周期调用（20~50 ms）
// 运行环境 / env:   IEC 61131-3 标准 ST；CODESYS / TwinCAT / 汇川 / S7-1500 移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本件仅通过静态编译闸，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_AtsDeadBusDetect : INT
VAR_INPUT
    rUa      : REAL;
    rUb      : REAL;
    rUc      : REAL;
    rRated   : REAL;
    rDeadPct : REAL;
    rLowPct  : REAL;
END_VAR
VAR_OUTPUT
    bDead         : BOOL;
    bPhaseLoss    : BOOL;
    bLowVolt      : BOOL;
    rMinPct       : REAL;
    rMaxPct       : REAL;
    rImbalancePct : REAL;
    bBadParam     : BOOL;
END_VAR
VAR
    rPa   : REAL;
    rPb   : REAL;
    rPc   : REAL;
    rUmin : REAL;
    rUmax : REAL;
    rAvg  : REAL;
END_VAR

FC_DL_AtsDeadBusDetect := 0;
bDead := FALSE;
bPhaseLoss := FALSE;
bLowVolt := FALSE;
rMinPct := 0.0;
rMaxPct := 0.0;
rImbalancePct := 0.0;
bBadParam := FALSE;

IF (rRated <= 0.0) OR (rDeadPct <= 0.0) OR (rLowPct <= 0.0) OR (rLowPct <= rDeadPct) THEN
    bBadParam := TRUE;
    FC_DL_AtsDeadBusDetect := -1;
    RETURN;
END_IF;

rPa := rUa / rRated * 100.0;
rPb := rUb / rRated * 100.0;
rPc := rUc / rRated * 100.0;

IF rPa < 0.0 THEN
    rPa := 0.0;
END_IF;
IF rPb < 0.0 THEN
    rPb := 0.0;
END_IF;
IF rPc < 0.0 THEN
    rPc := 0.0;
END_IF;

rMinPct := rPa;
IF rPb < rMinPct THEN
    rMinPct := rPb;
END_IF;
IF rPc < rMinPct THEN
    rMinPct := rPc;
END_IF;

rMaxPct := rPa;
IF rPb > rMaxPct THEN
    rMaxPct := rPb;
END_IF;
IF rPc > rMaxPct THEN
    rMaxPct := rPc;
END_IF;

rAvg := (rMaxPct + rMinPct) / 2.0;
IF rAvg > 0.0 THEN
    rImbalancePct := (rMaxPct - rMinPct) / rAvg * 100.0;
END_IF;

(* 三相全失压 *)
IF (rPa < rDeadPct) AND (rPb < rDeadPct) AND (rPc < rDeadPct) THEN
    bDead := TRUE;
END_IF;

(* 缺相：有一相跌到失压门槛以下，同时另有相仍在欠压门槛之上 *)
IF (NOT bDead) AND (rMinPct < rDeadPct) AND (rMaxPct >= rLowPct) THEN
    bPhaseLoss := TRUE;
END_IF;

(* 欠压：未达失压但低于欠压门槛 *)
IF (NOT bDead) AND (NOT bPhaseLoss) AND (rMinPct < rLowPct) THEN
    bLowVolt := TRUE;
END_IF;

FC_DL_AtsDeadBusDetect := 1;
END_FUNCTION
