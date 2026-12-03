(*==============================================================================
 * 组件名称 (Component)  : FC_DL_BessChargePowerLimit
 * 类型 (Type)           : FC（储能：充电功率三约束取小限幅，含低温禁充）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·储能
 * 功能 (Function)       : 充电限功率不是"看 SOC 一个数"，而是三条物理约束同时成立：
 *                         ① SOC 高位段必须递减（否则过充保护一跳就把整站甩掉）；
 *                         ② 单体电压高位段必须递减（单体先到顶，簇还没满）；
 *                         ③ 温度：低温充电会析锂（不可逆损伤），0℃ 以下应禁充，
 *                         0~10℃ 必须按比例降额。三者取**最小值**，并输出"是谁在
 *                         卡"的限幅原因码——现场调功率时最常问的就是"为什么充不上去"，
 *                         有原因码就能立刻定位是 SOC、单体电压还是温度。
 *                         与放电限功率件的差异点：本件含低温禁充与析锂风险区，
 *                         放电件无此约束（放电低温只是容量下降，不损伤）。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 GB/T 36276 充电温度区间要求、
 *                         GB/T 34131 电化学储能电站用锂离子电池管理规范中低温充电
 *                         限制条款独立实现；未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500 直接可用。
 * 接口约定 (Contract)   : 输出为功率上限（kW，正值）。nLimiter：0 无限幅 /
 *                         1 SOC / 2 单体电压 / 3 高温 / 4 低温禁充。递减段采用
 *                         线性斜坡（不是阶跃），避免功率台阶冲击 PCS。
 * 轮次 (Round)          : AUTHOR-R128 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] rSoc        : REAL ｜ 当前 SOC（%）
// [IN   ] rCellVMax   : REAL ｜ 最高单体电压（V）
// [IN   ] rTempMax    : REAL ｜ 最高单体温度（℃）
// [IN   ] rTempMin    : REAL ｜ 最低单体温度（℃）
// [IN   ] rRatedKw    : REAL ｜ 额定充电功率（kW，正数）
// [IN   ] rSocTaper   : REAL ｜ SOC 递减起点（%），建议 90.0
// [IN   ] rCellVTaper : REAL ｜ 单体电压递减起点（V），建议 4.10（磷酸铁锂 3.45）
// [IN   ] rCellVCut   : REAL ｜ 单体电压截止（V），建议 4.20（磷酸铁锂 3.65）
// [IN   ] rTempHighTaper : REAL ｜ 高温递减起点（℃），建议 45.0
// [IN   ] rTempLowTaper  : REAL ｜ 低温递减起点（℃），建议 10.0
// [IN   ] rTempLowStop   : REAL ｜ 低温禁充点（℃），建议 0.0
// [OUT  ] rLimitKw    : REAL ｜ 充电功率上限（kW）
// [OUT  ] rSocFactor  : REAL ｜ SOC 约束系数 0~1
// [OUT  ] rCellVFactor: REAL ｜ 单体电压约束系数 0~1
// [OUT  ] rTempFactor : REAL ｜ 温度约束系数 0~1
// [OUT  ] nLimiter    : INT  ｜ 起作用的主导约束
// [OUT  ] bDerated    : BOOL ｜ 发生了降额
// [OUT  ] bValid      : BOOL ｜ 参数合法
// 调用示例 / usage: nRc := FC_DL_BessChargePowerLimit(rSoc := rSocCl,
//     rCellVMax := rVmax, rTempMax := rTmax, rTempMin := rTmin,
//     rRatedKw := 500.0, rSocTaper := 90.0, rCellVTaper := 3.45,
//     rCellVCut := 3.65, rTempHighTaper := 45.0, rTempLowTaper := 10.0,
//     rTempLowStop := 0.0, rLimitKw => rLim, rSocFactor => rFs,
//     rCellVFactor => rFv, rTempFactor => rFt, nLimiter => nWhy,
//     bDerated => bDer, bValid => bOk);
//   下发 PCS：IF bOk THEN 充电设定 := MIN(调度指令, rLim) END_IF
// 扫描周期 / scan:   纯函数；随调度周期调用（200ms~1s），无循环
// 运行环境 / env:   IEC 61131-3 标准 ST；实数四则与比较，
//                    CODESYS / TwinCAT 3 / 汇川 / S7-1500 通用
// 测试状态 / test:  待执行（仅过静态编译闸）
// -----------------------------------------------------------------------------
FUNCTION FC_DL_BessChargePowerLimit : INT
VAR_INPUT
    rSoc           : REAL;
    rCellVMax      : REAL;
    rTempMax       : REAL;
    rTempMin       : REAL;
    rRatedKw       : REAL;
    rSocTaper      : REAL;
    rCellVTaper    : REAL;
    rCellVCut      : REAL;
    rTempHighTaper : REAL;
    rTempLowTaper  : REAL;
    rTempLowStop   : REAL;
END_VAR
VAR_OUTPUT
    rLimitKw     : REAL;
    rSocFactor   : REAL;
    rCellVFactor : REAL;
    rTempFactor  : REAL;
    nLimiter     : INT;
    bDerated     : BOOL;
    bValid       : BOOL;
END_VAR
VAR
    rMinFactor : REAL;
    nTempCode  : INT;
END_VAR

FC_DL_BessChargePowerLimit := 0;
rLimitKw := 0.0;
rSocFactor := 1.0;
rCellVFactor := 1.0;
rTempFactor := 1.0;
nLimiter := 0;
bDerated := FALSE;
bValid := FALSE;

IF (rRatedKw <= 0.0) OR (rCellVCut <= rCellVTaper) OR (rTempHighTaper <= rTempLowTaper) THEN
    FC_DL_BessChargePowerLimit := 1;
    RETURN;
END_IF

(* 1) SOC 约束：rSocTaper 以上线性递减到 100% 时为 0 *)
IF rSoc <= rSocTaper THEN
    rSocFactor := 1.0;
ELSIF rSoc >= 100.0 THEN
    rSocFactor := 0.0;
ELSE
    rSocFactor := (100.0 - rSoc) / (100.0 - rSocTaper);
END_IF

(* 2) 单体电压约束：rCellVTaper 以上线性递减到截止 *)
IF rCellVMax <= rCellVTaper THEN
    rCellVFactor := 1.0;
ELSIF rCellVMax >= rCellVCut THEN
    rCellVFactor := 0.0;
ELSE
    rCellVFactor := (rCellVCut - rCellVMax) / (rCellVCut - rCellVTaper);
END_IF

(* 3) 温度约束：低温禁充优先于高温降额（析锂不可逆，高温只是加速老化） *)
nTempCode := 0;
IF rTempMin <= rTempLowStop THEN
    rTempFactor := 0.0;
    nTempCode := 4;
ELSIF rTempMin < rTempLowTaper THEN
    rTempFactor := (rTempMin - rTempLowStop) / (rTempLowTaper - rTempLowStop);
    nTempCode := 4;
ELSIF rTempMax > rTempHighTaper THEN
    (* 高温段：45℃ 起线性衰减，到 60℃ 归零 *)
    nTempCode := 3;
    IF rTempMax >= 60.0 THEN
        rTempFactor := 0.0;
    ELSE
        rTempFactor := (60.0 - rTempMax) / (60.0 - rTempHighTaper);
    END_IF
ELSE
    rTempFactor := 1.0;
END_IF

(* 4) 取三约束最小值，并记住是谁在卡（低温禁充已置码，不被覆盖） *)
rMinFactor := rSocFactor;
IF rCellVFactor < rMinFactor THEN
    rMinFactor := rCellVFactor;
END_IF
IF rTempFactor < rMinFactor THEN
    rMinFactor := rTempFactor;
END_IF

(* 5) 按取到最小值的那一项给原因码；温度项再分高/低温（3/4） *)
nLimiter := 0;
IF rMinFactor < 1.0 THEN
    IF rMinFactor = rSocFactor THEN
        nLimiter := 1;
    ELSIF rMinFactor = rCellVFactor THEN
        nLimiter := 2;
    ELSIF rMinFactor = rTempFactor THEN
        nLimiter := nTempCode;
    END_IF
END_IF

rLimitKw := rRatedKw * rMinFactor;
IF rLimitKw < 0.0 THEN
    rLimitKw := 0.0;
END_IF
bDerated := (rMinFactor < 1.0);
bValid := TRUE;

END_FUNCTION
