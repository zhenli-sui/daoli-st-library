(*==============================================================================
 * 组件名称 (Component)  : FC_DL_FoodCipCondPhase
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·食品饮料·CIP
 * 功能 (Function)       :
 *   CIP 电导率判相：按四段带（水 / 界面 / 酸 / 碱）分类，配合变化率判稳定。
 *   只用幅值判相在酸碱切换时会误判——酸碱电导率区间重叠，所以必须叠加 bStable：
 *   变化率超过阈值的周期一律归为“界面”，等稳定后再定相，避免把过渡段当成品段。
 *   碱浓度按电导率斜率折算（mS/cm per %NaOH），这个斜率随水质硬度漂移，
 *   所以斜率做成输入、由化验室定期标定，代码里不写死。
 *   判相结果用于切换阀门与计时，不用于放行判定——放行必须靠化验。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据GB 12693（乳制品良好生产规范）、GB 4789（微生物检验）、GB 14881（食品生产通用卫生规范）、3-A Sanitary Standards（美国乳品卫生标准）、EHEDG Guideline Doc.8/20（无菌灌装与清洗）、ISO 22000 / HACCP、ICUMSA GS4/3-13（折光锤度换算）、GB/T 18455 与 GB 50072（冷库与工艺管道）；EHEDG Doc.20（在线清洗验证）、3-A Sanitary Standards、GB 12693 第 8 章（清洗消毒）、NaOH 溶液电导率-浓度标定曲线
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT
 * 接口约定 (Contract)   : 纯函数；电导率为负或阈值不递增返回 FALSE；bStable 为假时 nPhase 强制为 3（界面）
 * 轮次 (Round)          : AUTHOR-R148 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] fCond         : REAL                     ｜ 当前电导率 mS/cm（温补到 25 °C）
// [IN  ] fCondPrev     : REAL                     ｜ 上一周期电导率 mS/cm
// [IN  ] fRateLimit    : REAL                     ｜ 稳定判据：允许变化率 mS/cm per 周期
// [IN  ] fThWater      : REAL                     ｜ 水/界面分界 mS/cm（典型 2.0）
// [IN  ] fThAcid       : REAL                     ｜ 界面/酸分界 mS/cm（典型 25.0）
// [IN  ] fThCaustic    : REAL                     ｜ 酸/碱分界 mS/cm（典型 60.0）
// [IN  ] fNaohSlope    : REAL                     ｜ 碱浓度斜率 mS/cm per %NaOH（典型 4.5）
// [OUT ] nPhase        : INT                      ｜ 0 无效/1 水/2 碱/3 界面/4 酸
// [OUT ] fNaohPct      : REAL                     ｜ 折算碱浓度 %（仅 2 相有意义）
// [OUT ] fRate         : REAL                     ｜ 本周期变化率 mS/cm
// [OUT ] bStable       : BOOL                     ｜ 变化率在稳定带内
// 计算口径 / formula: rate=|Δcond|；stable=rate≤limit；band: ≤thWater→1, <thAcid→3, <thCaustic→4, ≥→2
// 调用示例 / usage:
//   bOk := FC_DL_FoodCipCondPhase(fCond := 72.0, fCondPrev := 71.6,
//            fRateLimit := 1.0, fThWater := 2.0, fThAcid := 25.0, fThCaustic := 60.0,
//            fNaohSlope := 4.5, nPhase => nPh, fNaohPct => fPct,
//            fRate => fR, bStable => bSt);
//   // 变化 0.4 ≤ 1.0 稳定；72 ≥ 60 → 碱相；碱浓度 = (72−2)/4.5 = 15.6%（常规 1.5~2.5%，偏高需稀释）
// 扫描周期 / scan:  CIP 程序每周期调用（典型 500 ms~1 s）；纯函数无状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_FoodCipCondPhase : BOOL
VAR_INPUT
    fCond          : REAL;
    fCondPrev      : REAL;
    fRateLimit     : REAL;
    fThWater       : REAL;
    fThAcid        : REAL;
    fThCaustic     : REAL;
    fNaohSlope     : REAL;
END_VAR
VAR_OUTPUT
    nPhase         : INT;
    fNaohPct       : REAL;
    fRate          : REAL;
    bStable        : BOOL;
END_VAR
VAR
    fR             : REAL;
    fPct           : REAL;
END_VAR
FC_DL_FoodCipCondPhase := FALSE;
nPhase := 0; fNaohPct := 0.0; fRate := 0.0; bStable := FALSE;

// 段 1｜输入域：阈值必须递增，否则分带无意义
IF (fCond < 0.0) OR (fCondPrev < 0.0) THEN
    RETURN;
END_IF;
IF (fThWater <= 0.0) OR (fThAcid <= fThWater) OR (fThCaustic <= fThAcid) THEN
    RETURN;
END_IF;
IF (fRateLimit <= 0.0) OR (fNaohSlope <= 0.0) THEN
    RETURN;
END_IF;

// 段 2｜变化率与稳定性
fR := fCond - fCondPrev;
IF fR < 0.0 THEN
    fR := -fR;
END_IF;
fRate := fR;
IF fR <= fRateLimit THEN
    bStable := TRUE;
END_IF;

// 段 3｜分带判相：不稳定一律归界面，避免过渡段被当成品段
IF NOT bStable THEN
    nPhase := 3;
ELSE
    IF fCond <= fThWater THEN
        nPhase := 1;
    ELSIF fCond < fThAcid THEN
        nPhase := 3;
    ELSIF fCond < fThCaustic THEN
        nPhase := 4;
    ELSE
        nPhase := 2;
    END_IF;
END_IF;

// 段 4｜碱浓度折算（只对碱相有意义，其他相输出 0）
IF nPhase = 2 THEN
    fPct := (fCond - fThWater) / fNaohSlope;
    IF fPct > 30.0 THEN
        fPct := 30.0;
    END_IF;
    fNaohPct := fPct;
END_IF;
FC_DL_FoodCipCondPhase := TRUE;
END_FUNCTION
