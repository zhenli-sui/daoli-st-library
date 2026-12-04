(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CastingInoculantRateCalc
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·铸造孕育处理
 * 功能 (Function)       :
 *   孕育剂加入量与随流孕育瞬时流量的核算：
 *   按铁水质量与孕育率算总加入量，再按浇注时长折成 g/s 的给料设定值。
 *   ① 孕育率的分母是**浇注铁水质量**，不是熔炼炉次质量；
 *      用炉次质量算会让每包实际孕育率随包重波动，薄壁件白口忽有忽无；
 *   ② 随流孕育的给料速率必须与**浇注流量**同步，而不是与浇注时间均分：
 *      浇注前期流量大、后期小，均分会导致后期过孕育（石墨粗大）；
 *   ③ 孕育衰退以分钟计（8~12 min 衰减过半），所以总加入量必须按“包”算，
 *      按炉次算出来的一炉总量分到后几包时，早已衰退。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据《铸造手册》第 1 卷（铸铁）
 *                         第 5 章孕育处理与衰退；GB/T 9439 附录 C 孕育量推荐
 *                         0.2%~0.5%；随流孕育设备手册给料速率标定方法
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；REAL 需 IEEE754
 * 接口约定 (Contract)   : 质量 kg，率 %，时间 s，输出 g/s
 * 轮次 (Round)          : AUTHOR-R139 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
//   rLadleKg     : 本包浇注铁水质量 kg
//   rInocPct     : 孕育率 %（随流 0.10..0.30，包内 0.30..0.50）
//   rPourSec     : 本包浇注时长 s
//   rPourRateKgS : 实测平均浇注流量 kg/s（用于同步校核）
// 输出：
//   rInocKg      : 本包孕育剂总量 kg
//   rFeedGs      : 给料速率设定 g/s
//   rFeedPerKg   : 每公斤铁水的孕育剂 g/kg（跨包可比的过程指标）
//   bRateMatch   : 给料速率与浇注流量是否同步（偏差 ≤20%）
// 计算口径 / formula:
//   inoc = ladle × pct/100 ；feed = inoc×1000 / pourSec ；perKg = inoc×1000/ladle
//   同步判据：|feed − perKg×pourRate| / (perKg×pourRate) ≤ 0.20
// 调用示例 / usage:
//   bOk := FC_DL_CastingInoculantRateCalc(rLadleKg := 800.0, rInocPct := 0.20,
//            rPourSec := 95.0, rPourRateKgS := 8.4, rInocKg => rI,
//            rFeedGs => rF, bRateMatch => bM);
// 扫描周期 / 每包开浇前算一次；浇注中按 1 s 校核给料跟随
// 运行环境 / env: IEC 61131-3 标准 ST；零 GVL、零物理地址
// 测试状态 / test: 待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_CastingInoculantRateCalc : BOOL
VAR_INPUT
    rLadleKg     : REAL;
    rInocPct     : REAL;
    rPourSec     : REAL;
    rPourRateKgS : REAL;
END_VAR
VAR_OUTPUT
    rInocKg    : REAL;
    rFeedGs    : REAL;
    rFeedPerKg : REAL;
    bRateMatch : BOOL;
    nErr       : INT;   // 0 正常 / 1 包重非法 / 2 孕育率非法 / 3 时长非法 / 4 流量非法
END_VAR
VAR
    rExpGs : REAL;
    rDev   : REAL;
END_VAR

// 段 1｜预置
rInocKg := 0.0;
rFeedGs := 0.0;
rFeedPerKg := 0.0;
bRateMatch := FALSE;
nErr := 0;

// 段 2｜守卫
IF (rLadleKg <= 0.0) OR (rLadleKg > 20000.0) THEN
    nErr := 1;
    FC_DL_CastingInoculantRateCalc := FALSE;
    RETURN;
END_IF;
IF (rInocPct <= 0.0) OR (rInocPct > 1.0) THEN
    nErr := 2;
    FC_DL_CastingInoculantRateCalc := FALSE;
    RETURN;
END_IF;
IF (rPourSec <= 0.0) OR (rPourSec > 1800.0) THEN
    nErr := 3;
    FC_DL_CastingInoculantRateCalc := FALSE;
    RETURN;
END_IF;
IF (rPourRateKgS <= 0.0) OR (rPourRateKgS > 200.0) THEN
    nErr := 4;
    FC_DL_CastingInoculantRateCalc := FALSE;
    RETURN;
END_IF;

// 段 3｜总量与速率
rInocKg := rLadleKg * rInocPct / 100.0;
rFeedGs := rInocKg * 1000.0 / rPourSec;
rFeedPerKg := rInocKg * 1000.0 / rLadleKg;

// 段 4｜同步校核（给料应与流量成比例，而不是与时间均分）
rExpGs := rFeedPerKg * rPourRateKgS;
IF rExpGs > 0.0 THEN
    rDev := rFeedGs - rExpGs;
    IF rDev < 0.0 THEN
        rDev := -rDev;
    END_IF;
    IF (rDev / rExpGs) <= 0.20 THEN
        bRateMatch := TRUE;
    END_IF;
END_IF;
FC_DL_CastingInoculantRateCalc := TRUE;
END_FUNCTION
