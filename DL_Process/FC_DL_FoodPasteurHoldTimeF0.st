(*==============================================================================
 * 组件名称 (Component)  : FC_DL_FoodPasteurHoldTimeF0
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·食品饮料·杀菌
 * 功能 (Function)       :
 *   保持管停留时间与 F0 累积：停留时间按管内容积除以体积流量算（t = V/Q），
 *   不是按管长除以流速——因为换管径后流速与容积同时变，用容积法只需现场量一次容积。
 *   F0 用等效杀菌率 L = 10^((T−121.1)/10) 逐周期累加，z 取 10 °C（肉毒杆菌标准值）。
 *   为什么要两个数一起给：停留时间够但温度不足（或反之）都不算杀菌达标，
 *   只报其中一个会掩盖另一种失效，所以 bHoldOk 与 F0 分开输出、由上层合判。
 *   温度越界（<−10 或 >160 °C）判表计异常，不给合格、不累积 F0。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据GB 12693（乳制品良好生产规范）、GB 4789（微生物检验）、GB 14881（食品生产通用卫生规范）、3-A Sanitary Standards（美国乳品卫生标准）、EHEDG Guideline Doc.8/20（无菌灌装与清洗）、ISO 22000 / HACCP、ICUMSA GS4/3-13（折光锤度换算）、GB/T 18455 与 GB 50072（冷库与工艺管道）；GB 4789.26（商业无菌检验）、FDA 21 CFR 113（低酸罐头热力杀菌）、F0 参考温度 121.1 °C / z = 10 °C（Bigelow 法）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT
 * 接口约定 (Contract)   : 纯函数；fF0Acc 由调用方持有并在每周期回灌，越界输入返回 FALSE 且不改累积值
 * 轮次 (Round)          : AUTHOR-R148 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] fPipeVol_m3   : REAL                     ｜ 保持管内容积 m³（含弯头，实测）
// [IN  ] fFlow_m3h     : REAL                     ｜ 体积流量 m³/h
// [IN  ] fTempC        : REAL                     ｜ 保持管出口温度 °C
// [IN  ] fDt_s         : REAL                     ｜ 本周期时长 s
// [IN  ] fHoldMin_s    : REAL                     ｜ 工艺要求最短停留时间 s（HTST 典型 15）
// [INOUT] fF0Acc        : REAL                     ｜ F0 累积值 min（调用方持有）
// [OUT ] fHold_s       : REAL                     ｜ 停留时间 s
// [OUT ] fLethality    : REAL                     ｜ 当前等效杀菌率 L
// [OUT ] bHoldOk       : BOOL                     ｜ 停留时间达到工艺下限
// 计算口径 / formula: t_s = V/Q×3600；L = 10^((T−121.1)/10)；F0 += L×Δt/60
// 调用示例 / usage:
//   bOk := FC_DL_FoodPasteurHoldTimeF0(fPipeVol_m3 := 0.0185, fFlow_m3h := 4.2,
//            fTempC := 75.0, fDt_s := 0.5, fHoldMin_s := 15.0,
//            fF0Acc := fF0, fHold_s => fHold, fLethality => fL, bHoldOk => bHoldOk);
//   // 18.5 L ÷ 4.2 m³/h = 15.9 s ≥ 15 s 合格；75 °C 时 L = 10^(−4.61) = 2.45e-5，
//   // 跑满 15.9 s 只积 6.5e-6 min —— 说明 HTST 的 F0 本来就极小，判杀菌要看温度-时间双条件
// 扫描周期 / scan:  工艺任务每周期调用（典型 100~500 ms）；F0 累积精度由 fDt_s 与实际周期一致保证
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_FoodPasteurHoldTimeF0 : BOOL
VAR_INPUT
    fPipeVol_m3    : REAL;
    fFlow_m3h      : REAL;
    fTempC         : REAL;
    fDt_s          : REAL;
    fHoldMin_s     : REAL;
END_VAR
VAR_OUTPUT
    fHold_s        : REAL;
    fLethality     : REAL;
    bHoldOk        : BOOL;
END_VAR
VAR_IN_OUT
    fF0Acc         : REAL;
END_VAR
VAR
    fL             : REAL;
END_VAR
FC_DL_FoodPasteurHoldTimeF0 := FALSE;
fHold_s := 0.0; fLethality := 0.0; bHoldOk := FALSE;

// 段 1｜输入域：流量/容积/周期必须为正，温度须在工艺可达域内
IF (fFlow_m3h <= 0.0) OR (fPipeVol_m3 <= 0.0) OR (fDt_s <= 0.0) OR (fDt_s > 60.0) THEN
    RETURN;
END_IF;
IF (fTempC < -10.0) OR (fTempC > 160.0) THEN
    RETURN;
END_IF;

// 段 2｜停留时间：容积法，换管径后只需重测容积
fHold_s := fPipeVol_m3 / fFlow_m3h * 3600.0;
IF fHold_s > 3600.0 THEN
    fHold_s := 3600.0;
END_IF;

// 段 3｜等效杀菌率与 F0 累积（z = 10 °C）
fL := EXPT(10.0, (fTempC - 121.1) / 10.0);
IF fL > 1.0E6 THEN
    fL := 1.0E6;
END_IF;
fLethality := fL;
fF0Acc := fF0Acc + fL * fDt_s / 60.0;

// 段 4｜双条件分开判：停留时间达标与温度达标不能互相顶替
bHoldOk := fHold_s >= fHoldMin_s;
FC_DL_FoodPasteurHoldTimeF0 := TRUE;
END_FUNCTION
