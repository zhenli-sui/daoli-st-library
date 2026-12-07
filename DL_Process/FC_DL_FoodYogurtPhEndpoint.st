(*==============================================================================
 * 组件名称 (Component)  : FC_DL_FoodYogurtPhEndpoint
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·食品饮料·发酵
 * 功能 (Function)       :
 *   酸奶发酵 pH 下降速率与终点外推：速率取两点差分（正数表示在酸化），
 *   终点剩余时间按当前速率线性外推。线性外推只在 pH 4.8~5.2 段可信，
 *   因为乳酸菌产酸在这个区间近似零级，pH 4.5 以下进入平台，外推会严重偏乐观，
 *   所以 bStalled 专门判“速率低于下限”，提示已进入平台期而不是继续等。
 *   速率单位 pH/min，与配料单、发酵罐温控表一致，不做无量纲化。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据GB 12693（乳制品良好生产规范）、GB 4789（微生物检验）、GB 14881（食品生产通用卫生规范）、3-A Sanitary Standards（美国乳品卫生标准）、EHEDG Guideline Doc.8/20（无菌灌装与清洗）、ISO 22000 / HACCP、ICUMSA GS4/3-13（折光锤度换算）、GB/T 18455 与 GB 50072（冷库与工艺管道）；GB 19302（发酵乳）、乳酸菌发酵产酸动力学（零级近似段 pH 4.8~5.2）、IDF 手册发酵章节
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT
 * 接口约定 (Contract)   : 纯函数；间隔 ≤0、pH 超出 3.0~7.5 返回 FALSE；外推上限 240 min 防止给出荒谬值
 * 轮次 (Round)          : AUTHOR-R148 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] fPhNow        : REAL                     ｜ 当前 pH
// [IN  ] fPhPrev       : REAL                     ｜ 上次 pH
// [IN  ] fDtMin        : REAL                     ｜ 两次采样间隔 min
// [IN  ] fPhTarget     : REAL                     ｜ 目标 pH（典型 4.6）
// [IN  ] fRateMin      : REAL                     ｜ 有效产酸速率下限 pH/min（典型 0.01）
// [OUT ] fRate         : REAL                     ｜ 产酸速率 pH/min（正值=在酸化）
// [OUT ] fEtaMin       : REAL                     ｜ 到目标剩余时间 min（平台期为 −1）
// [OUT ] bReached      : BOOL                     ｜ 已达目标 pH
// [OUT ] bStalled      : BOOL                     ｜ 速率低于下限（平台期）
// 计算口径 / formula: rate=(prev−now)/Δt；eta=(now−target)/rate；stalled: rate<rateMin
// 调用示例 / usage:
//   bOk := FC_DL_FoodYogurtPhEndpoint(fPhNow := 4.72, fPhPrev := 4.85,
//            fDtMin := 10.0, fPhTarget := 4.60, fRateMin := 0.01,
//            fRate => fR, fEtaMin => fEta, bReached => bR, bStalled => bS);
//   // rate = (4.85−4.72)/10 = 0.013 pH/min；eta = (4.72−4.60)/0.013 = 9.2 min
//   // 若 10 min 后只降到 4.71（rate 0.001 < 0.01）→ bStalled，进平台期应降温终止发酵
// 扫描周期 / scan:  每 1~5 min 调用一次（pH 变化慢，高频无意义）
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_FoodYogurtPhEndpoint : BOOL
VAR_INPUT
    fPhNow         : REAL;
    fPhPrev        : REAL;
    fDtMin         : REAL;
    fPhTarget      : REAL;
    fRateMin       : REAL;
END_VAR
VAR_OUTPUT
    fRate          : REAL;
    fEtaMin        : REAL;
    bReached       : BOOL;
    bStalled       : BOOL;
END_VAR
VAR
    fR             : REAL;
    fE             : REAL;
END_VAR
FC_DL_FoodYogurtPhEndpoint := FALSE;
fRate := 0.0; fEtaMin := -1.0; bReached := FALSE; bStalled := FALSE;

// 段 1｜输入域
IF (fDtMin <= 0.0) OR (fDtMin > 240.0) THEN
    RETURN;
END_IF;
IF (fPhNow < 3.0) OR (fPhNow > 7.5) OR (fPhPrev < 3.0) OR (fPhPrev > 7.5) THEN
    RETURN;
END_IF;
IF (fPhTarget < 3.0) OR (fPhTarget > 7.0) THEN
    RETURN;
END_IF;

// 段 2｜速率（正=酸化）与终点判定
fR := (fPhPrev - fPhNow) / fDtMin;
fRate := fR;
IF fPhNow <= fPhTarget THEN
    bReached := TRUE;
    fEtaMin := 0.0;
    FC_DL_FoodYogurtPhEndpoint := TRUE;
    RETURN;
END_IF;

// 段 3｜平台期判据先于外推：速率不足时外推值没有工程意义
IF fR < fRateMin THEN
    bStalled := TRUE;
    fEtaMin := -1.0;
    FC_DL_FoodYogurtPhEndpoint := TRUE;
    RETURN;
END_IF;

// 段 4｜线性外推，上限 240 min
fE := (fPhNow - fPhTarget) / fR;
IF fE > 240.0 THEN
    fE := 240.0;
END_IF;
fEtaMin := fE;
FC_DL_FoodYogurtPhEndpoint := TRUE;
END_FUNCTION
