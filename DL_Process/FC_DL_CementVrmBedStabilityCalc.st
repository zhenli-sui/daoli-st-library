(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CementVrmBedStabilityCalc
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·水泥粉磨与余热
 * 功能 (Function)       :
 *   立磨（辊式磨）料床稳定性评分与研磨压力建议：
 *      料床厚度无法直接测量，工程上用"磨内压差 + 循环风量"双偏差刻画：压差偏高=料床偏厚（喂料过多或风量不足），
 *      压差偏低=料床偏薄（振动、辊面直接接触风险）。评分 0~100，低于 60 判不稳定。
 *      为什么不能只看压差：同样的压差偏差，风量同向偏差会把"料厚"与"风量错配"混成一件事，
 *      而两者的处置方向相反（减料 vs 加风）。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 GB/T 21372（硅酸盐水泥熟料）、GB 175（通用硅酸盐水泥）、GB 16780（水泥单位产品能耗限额）、JC/T 730（水泥回转窑热平衡测定）、《水泥工业粉磨系统设计手册》（辊压机联合粉磨/立磨）、《水泥窑余热发电技术》（SP 炉）、HJ 662（水泥窑 NOx 治理 SNCR）、JJF 1070（定量包装商品净含量计量检验）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/DWORD/BYTE
 * 接口约定 (Contract)   : 压差 kPa、风量 m³/h、研磨压力 MPa；输出评分 0~100 与压力建议 MPa（钳在 Pmin~Pmax）
 * 轮次 (Round)          : AUTHOR-R151 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] fMillDpKpa       : REAL                       ｜ 磨内压差 kPa
// [IN  ] fDpRefKpa        : REAL                       ｜ 压差设定 kPa
// [IN  ] fAirFlowM3h      : REAL                       ｜ 循环风量 m³/h
// [IN  ] fAirRefM3h       : REAL                       ｜ 风量设定 m³/h
// [IN  ] fPressRefMpa     : REAL                       ｜ 研磨压力设定 MPa
// [IN  ] fPressMinMpa     : REAL                       ｜ 研磨压力下限 MPa
// [IN  ] fPressMaxMpa     : REAL                       ｜ 研磨压力上限 MPa
// [OUT ] fScore           : REAL                       ｜ 料床稳定性评分 0~100
// [OUT ] fPressRecMpa     : REAL                       ｜ 研磨压力建议 MPa
// [OUT ] fDpDevPct        : REAL                       ｜ 压差偏差 %（带符号）
// [OUT ] bBedLow          : BOOL                       ｜ 料床偏薄（<−15%）
// [OUT ] bBedHigh         : BOOL                       ｜ 料床偏厚（>+15%）
// [OUT ] bUnstable        : BOOL                       ｜ 不稳定（评分<60）
// [LOC ] nAirDev          : REAL                       ｜ 风量相对偏差（无量纲）
// 计算口径 / formula: dDp=(Dp-DpRef)/DpRef；dAir=(Air-AirRef)/AirRef；Score=100·(1-0.6|dDp|-0.4|dAir|)；Prec=Pref·(1+0.3·dDp) 钳位
// 调用示例 / usage:
//   bOk := FC_DL_CementVrmBedStabilityCalc(fMillDpKpa := 6.2, fDpRefKpa := 5.5,
//           fAirFlowM3h := 210000.0, fAirRefM3h := 200000.0, fPressRefMpa := 9.0,
//           fPressMinMpa := 6.0, fPressMaxMpa := 12.0, fScore => fScore,
//           fPressRecMpa => fPrec, fDpDevPct => fDpDev, bBedLow => bLow,
//           bBedHigh => bHigh, bUnstable => bUnst);
//   // 期望输出: fScore=90.36 fPrec=9.344 fDpDev=12.73 bLow=False bHigh=False bUnst=False
// 扫描周期 / scan:  工艺参数变更（配比/规格切换）时一次；纯函数无状态，可放 200~500 ms 任务周期
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关，REAL 单精度足够
// 测试状态 / test:  待执行（仅过静态编译闸与示例联合编译，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_CementVrmBedStabilityCalc : BOOL
VAR_INPUT
    fMillDpKpa       : REAL                      ;  // 磨内压差 kPa / Mill differential pressure
    fDpRefKpa        : REAL                      ;  // 压差设定 kPa / Differential pressure setpoint
    fAirFlowM3h      : REAL                      ;  // 循环风量 m³/h / Circulating air flow
    fAirRefM3h       : REAL                      ;  // 风量设定 m³/h / Air flow setpoint
    fPressRefMpa     : REAL                      ;  // 研磨压力设定 MPa / Grinding pressure setpoint
    fPressMinMpa     : REAL                      ;  // 研磨压力下限 MPa / Min grinding pressure
    fPressMaxMpa     : REAL                      ;  // 研磨压力上限 MPa / Max grinding pressure
END_VAR
VAR_OUTPUT
    fScore           : REAL                      ;  // 料床稳定性评分 0~100 / Bed stability score
    fPressRecMpa     : REAL                      ;  // 研磨压力建议 MPa / Recommended grinding pressure
    fDpDevPct        : REAL                      ;  // 压差偏差 %（带符号） / Signed differential pressure deviation
    bBedLow          : BOOL                      ;  // 料床偏薄（<−15%） / Thin bed
    bBedHigh         : BOOL                      ;  // 料床偏厚（>+15%） / Thick bed
    bUnstable        : BOOL                      ;  // 不稳定（评分<60） / Unstable bed
END_VAR
VAR
    nAirDev          : REAL                      ;  // 风量相对偏差（无量纲） / Air flow relative deviation
END_VAR

IF (fDpRefKpa <= 0.0) OR (fAirRefM3h <= 0.0) THEN
    fScore := 0.0; fPressRecMpa := fPressRefMpa; fDpDevPct := 0.0;
    bBedLow := FALSE; bBedHigh := FALSE; bUnstable := TRUE;
    RETURN;
END_IF;

fDpDevPct := (fMillDpKpa - fDpRefKpa) / fDpRefKpa * 100.0;
nAirDev := (fAirFlowM3h - fAirRefM3h) / fAirRefM3h;

fScore := 100.0 - 100.0 * (0.6 * ABS(fDpDevPct / 100.0) + 0.4 * ABS(nAirDev));
IF fScore < 0.0 THEN fScore := 0.0; END_IF;

bBedLow  := fDpDevPct < -15.0;
bBedHigh := fDpDevPct > 15.0;

fPressRecMpa := fPressRefMpa * (1.0 + 0.3 * fDpDevPct / 100.0);
IF fPressRecMpa < fPressMinMpa THEN fPressRecMpa := fPressMinMpa; END_IF;
IF fPressRecMpa > fPressMaxMpa THEN fPressRecMpa := fPressMaxMpa; END_IF;

bUnstable := fScore < 60.0;
FC_DL_CementVrmBedStabilityCalc := bUnstable = FALSE;

END_FUNCTION
