(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CastingShotBlastCycleCalc
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·铸造抛丸清理
 * 功能 (Function)       :
 *   抛丸清理的循环时间与丸料消耗核算：按待清理表面积、目标覆盖率与丸料流量
 *   算清理时长，并按单位面积丸料消耗算丸料补加量。
 *   ① 覆盖率是**统计意义**的：100% 覆盖率只表示“每个点平均被击中一次”，
 *      实际仍有 37% 面积未被击中（泊松 e^-1），所以工艺上要求 200%~300%；
 *   ② 清理时间与表面积成正比、与丸料流量成反比，但流量超过抛丸器额定值后
 *      只是丸料互撞、效率不再上升，故必须按台数封顶，不能无限缩短节拍；
 *   ③ 单位面积丸料消耗含“被铸件带走”的部分，与覆盖率不是线性关系：
 *      深腔件带走量是平板件的 1.5~2 倍，需按件型给系数。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据《铸造手册》第 5 卷（清理）
 *                         第 2 章抛丸清理与覆盖率；SAE J442/J443 喷丸覆盖率
 *                         测定（覆盖率与泊松分布 e^-λ 关系）；抛丸器额定抛丸量
 *                         典型 250 kg/min·台
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；REAL 需 IEEE754
 * 接口约定 (Contract)   : 面积 m²，流量 kg/min，输出时间 min 与丸料 kg
 * 轮次 (Round)          : AUTHOR-R139 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
//   rAreaM2      : 待清理表面积 m²（按件型展开）
//   rCoveragePct : 目标覆盖率 %（典型 200..300）
//   rShotPerM2   : 每 100% 覆盖率每 m² 的丸料消耗 kg/m²（平板 0.8..1.2，深腔 ×1.5..2）
//   rFlowKgMin   : 单台抛丸器抛丸量 kg/min，多台按合计给
//   rUtilPct     : 抛丸器有效利用率 %（工件遮挡、方向损失，典型 60..80）
// 输出：
//   rShotKg      : 本次清理丸料投入 kg
//   rCycleMin    : 清理循环时间 min
//   rUnhitPct    : 给定覆盖率下理论未击中面积比例 %（=100×e^−λ，λ=覆盖率/100）
//   bReasonable  : 循环时间是否落在 1..60 min
// 计算口径 / formula:
//   shot = area × (coverage/100) × shotPerM2
//   cycle = shot / (flow × util/100)
//   unhit = 100 × exp(−coverage/100)
// 调用示例 / usage:
//   bOk := FC_DL_CastingShotBlastCycleCalc(rAreaM2 := 12.0, rCoveragePct := 200.0,
//            rShotPerM2 := 1.0, rFlowKgMin := 500.0, rUtilPct := 70.0,
//            rShotKg => rS, rCycleMin => rC, rUnhitPct => rU);
// 扫描周期 / 每批次清理前算一次；丸料补加按班累计
// 运行环境 / env: IEC 61131-3 标准 ST；零 GVL、零物理地址
// 测试状态 / test: 待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_CastingShotBlastCycleCalc : BOOL
VAR_INPUT
    rAreaM2      : REAL;
    rCoveragePct : REAL;
    rShotPerM2   : REAL;
    rFlowKgMin   : REAL;
    rUtilPct     : REAL;
END_VAR
VAR_OUTPUT
    rShotKg      : REAL;
    rCycleMin    : REAL;
    rUnhitPct    : REAL;
    bReasonable  : BOOL;
    nErr         : INT;   // 0 正常 / 1 面积非法 / 2 覆盖率非法 / 3 消耗系数非法 / 4 流量非法 / 5 利用率非法
END_VAR
VAR
    rLam  : REAL;
    rRate : REAL;
END_VAR

// 段 1｜预置
rShotKg := 0.0;
rCycleMin := 0.0;
rUnhitPct := 0.0;
bReasonable := FALSE;
nErr := 0;

// 段 2｜守卫
IF (rAreaM2 <= 0.0) OR (rAreaM2 > 5000.0) THEN
    nErr := 1;
    FC_DL_CastingShotBlastCycleCalc := FALSE;
    RETURN;
END_IF;
IF (rCoveragePct < 100.0) OR (rCoveragePct > 1000.0) THEN
    nErr := 2;
    FC_DL_CastingShotBlastCycleCalc := FALSE;
    RETURN;
END_IF;
IF (rShotPerM2 <= 0.0) OR (rShotPerM2 > 20.0) THEN
    nErr := 3;
    FC_DL_CastingShotBlastCycleCalc := FALSE;
    RETURN;
END_IF;
IF (rFlowKgMin <= 0.0) OR (rFlowKgMin > 5000.0) THEN
    nErr := 4;
    FC_DL_CastingShotBlastCycleCalc := FALSE;
    RETURN;
END_IF;
IF (rUtilPct <= 10.0) OR (rUtilPct > 100.0) THEN
    nErr := 5;
    FC_DL_CastingShotBlastCycleCalc := FALSE;
    RETURN;
END_IF;

// 段 3｜丸料投入与循环时间
rShotKg := rAreaM2 * (rCoveragePct / 100.0) * rShotPerM2;
rRate := rFlowKgMin * (rUtilPct / 100.0);
IF rRate <= 0.0 THEN
    nErr := 4;
    FC_DL_CastingShotBlastCycleCalc := FALSE;
    RETURN;
END_IF;
rCycleMin := rShotKg / rRate;

// 段 4｜未击中比例（泊松 e^-λ，说明“100% 覆盖”并非全覆盖）
rLam := rCoveragePct / 100.0;
rUnhitPct := 100.0 * EXP(-rLam);

// 段 5｜节拍合理性
IF (rCycleMin >= 1.0) AND (rCycleMin <= 60.0) THEN
    bReasonable := TRUE;
END_IF;
FC_DL_CastingShotBlastCycleCalc := TRUE;
END_FUNCTION
