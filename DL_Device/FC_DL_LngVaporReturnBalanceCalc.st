(*==============================================================================
 * 组件名称 (Component)  : FC_DL_LngVaporReturnBalanceCalc
 * 所属子库 (Sublibrary) : DL_Device ｜ 类型 (Type) : FC ｜ 复杂度 (Complexity) : C2
 * 当前版本 (Version)    : 1.0.0        轮次 (Round) : R104 / 工单 WO-R104
 * 兼容性 (Platform)     : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop / Machine Expert
 *                         仅依赖纯 IEC 61131-3 标准元素，零厂商方言
 * 功能描述 (Function)   : 槽车卸料回气量与压力平衡核算。两出口：
 *                         ① 回气需求量 —— 卸料时液体流出槽车，槽车内容积必须由储罐
 *                            回气等体积补足，否则槽车压力会迅速下降形成负压，导致卸料
 *                            泵汽蚀、卸料中止。需求量按液体气化等价体积乘 1.02 余量后
 *                            扣除实际回气量得到，是回气压缩机给定与回气管路蝶阀开度的
 *                            基础量；
 *                         ② 槽车压力偏差 —— 实测槽车压力与目标保压值之差，负偏差即
 *                            槽车被抽得太狠，正偏差即回气过量把槽车顶压。
 *                         工艺背景：槽车保压一般维持 100 ~ 130 kPa，偏低汽蚀、偏高顶压，
 *                         故偏差出口同时供两侧联锁。
 * 入参表 (Inputs)       : fLiquidFlow 卸料液体流量 [m3/h] 典型 100.0
 *                         fVaporFlow  实际回气流量 [Nm3/h] 典型 60000.0
 *                         fTruckPress 槽车压力 [kPa] 典型 108.0
 * 出参表 (Outputs)      : fReturnNeed 回气需求量 [Nm3/h] ｜ fPressDev 压力偏差 [kPa] ｜ bValid
 * 单位 (Units)          : 液体流量 [m3/h] ｜ 气量 [Nm3/h] ｜ 压力 [kPa] ｜
 *                         气化比 [Nm3/m3] ｜ 余量系数 [-]
 * 手算算例 (Example)    : fLiquidFlow = 100.0 m3/h，fVaporFlow = 60000.0 Nm3/h，
 *                         fTruckPress = 108.0 kPa
 *                         常数：LNG 气化比 600.0 Nm3/m3，回气余量系数 1.02，
 *                         槽车目标保压 120.0 kPa
 *                         ① 气化等价体积 = 100.0 x 600.0 = 60000.0000 Nm3/h
 *                         ② 含余量需求 = 60000.0 x 1.02 = 61200.0000 Nm3/h
 *                         ③ 回气需求 = 61200.0 - 60000.0 = 1200.0000 Nm3/h
 *                         ④ 压力偏差 = 108.0 - 120.0 = -12.0000 kPa（负偏差＝槽车被抽）
 *                         ⑤ 两项均在域内 → bValid = TRUE
 *                         （算例按十进制手算，LREAL 复算末位差 <= 1E-9）
 * 错误码表 (Codes)      : 本件为 FC，无码输出；入参非有限 / 流量与压力越域 / 出口非有限
 *                         任一成立即 bValid = FALSE，两出口改写安全值 0.0（回气需求报零
 *                         由上层判为计量失效；压力偏差报零表示「无偏」，须靠 bValid 拦）
 * 红线自检 (Redline)    : R19 非有限闸覆盖 3 个实型入参 ∪ 5 个中间量 ∪ 2 个出口量；
 *                         R22 出口只在末尾单点写、主体无 RETURN；R4 无动态分母，
 *                         全部除数为字面常量或已在域闸内保证 > 0 的流量
 * 修订历史 (Revision)   : 2026-12-01  v1.0.0  首版入库 · R104 · F2 族 16/20
 *============================================================================*)
FUNCTION FC_DL_LngVaporReturnBalanceCalc : BOOL
VAR_INPUT
    fLiquidFlow : LREAL;   // 卸料液体流量 [m3/h] / Unloading liquid flow [m3 per hour]
    fVaporFlow  : LREAL;   // 实际回气流量 [Nm3/h] / Actual vapour return flow [Nm3 per hour]
    fTruckPress : LREAL;   // 槽车压力 [kPa] / Truck tank pressure [kPa]
END_VAR
VAR_OUTPUT
    fReturnNeed : LREAL;   // 回气需求量 [Nm3/h] / Required vapour return flow [Nm3 per hour]
    fPressDev   : LREAL;   // 槽车压力偏差 [kPa] / Truck pressure deviation [kPa]
    bValid      : BOOL;    // 结果可信标志 [-] / Result validity flag
END_VAR
VAR
    _fGasEquiv : LREAL := 0.0;   // 气化等价体积 [Nm3/h] / Vapour equivalent volume [Nm3 per hour]
    _fDemand   : LREAL := 0.0;   // 含余量需求 [Nm3/h] / Demand with margin [Nm3 per hour]
    _fNeed     : LREAL := 0.0;   // 回气需求意图 [Nm3/h] / Return demand intent [Nm3 per hour]
    _fDev      : LREAL := 0.0;   // 压力偏差意图 [kPa] / Pressure deviation intent [kPa]
    _bFin      : BOOL := FALSE;  // 入参有限性闸 [-] / Input finiteness gate
    _bDom      : BOOL := FALSE;  // 组态域闸 [-] / Configuration domain gate
    _bMid      : BOOL := FALSE;  // 中间量有限性闸 [-] / Intermediate finiteness gate
    _bOut      : BOOL := FALSE;  // 出口有限性闸 [-] / Outlet finiteness gate
END_VAR
VAR CONSTANT
    DL_LVB_GAS_EQ   : LREAL := 600.0;      // LNG 气化比 [Nm3/m3] / Gas equivalent of LNG
    DL_LVB_MARGIN   : LREAL := 1.02;       // 回气余量系数 [-] / Vapour return margin
    DL_LVB_P_SP     : LREAL := 120.0;      // 槽车目标保压 [kPa] / Target truck pressure [kPa]
    DL_LVB_FLOW_MAX : LREAL := 2000.0;     // 卸料流量上限 [m3/h] / Liquid flow ceiling
    DL_LVB_VAP_MAX  : LREAL := 1200000.0;  // 回气流量上限 [Nm3/h] / Vapour flow ceiling
    DL_LVB_P_MIN    : LREAL := 50.0;       // 槽车压力下限 [kPa] / Truck pressure floor
    DL_LVB_P_MAX    : LREAL := 600.0;      // 槽车压力上限 [kPa] / Truck pressure ceiling
    DL_LVB_NEED_MAX : LREAL := 1200000.0;  // 回气需求量程上限 [Nm3/h] / Return demand ceiling
    DL_LVB_DEV_MAX  : LREAL := 500.0;      // 偏差量程上限 [kPa] / Deviation range ceiling
    DL_LVB_ZERO     : LREAL := 0.0;        // 零基准 [-] / Zero base
END_VAR

(*--- 段 0｜出口预置安全值：回气给定不得以污染值下发（R19） ---*)
fReturnNeed := 0.0;   // 回气需求安全值 [Nm3/h] / Safe return demand
fPressDev   := 0.0;   // 压力偏差安全值 [kPa] / Safe pressure deviation
bValid      := FALSE; // 可信标志预置 FALSE / Validity preset FALSE

(*--- 段 1｜入参非有限闸：NaN 自反 + Inf 差值自减双判（R19 / R79） ---*)
_bFin := TRUE;
IF (fLiquidFlow <> fLiquidFlow) OR ((fLiquidFlow - fLiquidFlow) <> (fLiquidFlow - fLiquidFlow)) THEN _bFin := FALSE; END_IF
IF (fVaporFlow <> fVaporFlow) OR ((fVaporFlow - fVaporFlow) <> (fVaporFlow - fVaporFlow)) THEN _bFin := FALSE; END_IF
IF (fTruckPress <> fTruckPress) OR ((fTruckPress - fTruckPress) <> (fTruckPress - fTruckPress)) THEN _bFin := FALSE; END_IF

(*--- 段 2｜组态域闸：流量与压力必须落量程 ---*)
_bDom := TRUE;
IF (fLiquidFlow < DL_LVB_ZERO) OR (fLiquidFlow > DL_LVB_FLOW_MAX) THEN _bDom := FALSE; END_IF
IF (fVaporFlow < DL_LVB_ZERO) OR (fVaporFlow > DL_LVB_VAP_MAX) THEN _bDom := FALSE; END_IF
IF (fTruckPress < DL_LVB_P_MIN) OR (fTruckPress > DL_LVB_P_MAX) THEN _bDom := FALSE; END_IF

(*--- 段 3｜意图计算一：气化等价体积与含余量需求 ---*)
_fGasEquiv := fLiquidFlow * DL_LVB_GAS_EQ;      // 乘常量 600.0
_fDemand   := _fGasEquiv * DL_LVB_MARGIN;       // 乘常量 1.02

(*--- 段 4｜意图计算二：回气需求（不足按 0 处理，禁止负给定） ---*)
_fNeed := _fDemand - fVaporFlow;
IF _fNeed < DL_LVB_ZERO THEN _fNeed := DL_LVB_ZERO; END_IF
_fNeed := LIMIT(DL_LVB_ZERO, _fNeed, DL_LVB_NEED_MAX);

(*--- 段 5｜意图计算三：槽车压力偏差（保留符号，两侧联锁各自取用） ---*)
_fDev := fTruckPress - DL_LVB_P_SP;
_fDev := LIMIT(-DL_LVB_DEV_MAX, _fDev, DL_LVB_DEV_MAX);

(*--- 段 6｜中间量非有限闸：本拍累积量逐项双判（R19） ---*)
_bMid := TRUE;
IF (_fGasEquiv <> _fGasEquiv) OR ((_fGasEquiv - _fGasEquiv) <> (_fGasEquiv - _fGasEquiv)) THEN _bMid := FALSE; END_IF
IF (_fDemand <> _fDemand) OR ((_fDemand - _fDemand) <> (_fDemand - _fDemand)) THEN _bMid := FALSE; END_IF
IF (_fNeed <> _fNeed) OR ((_fNeed - _fNeed) <> (_fNeed - _fNeed)) THEN _bMid := FALSE; END_IF
IF (_fDev <> _fDev) OR ((_fDev - _fDev) <> (_fDev - _fDev)) THEN _bMid := FALSE; END_IF

(*--- 段 7｜出口量非有限闸：两个模拟出口逐项双判（R19） ---*)
_bOut := TRUE;
IF (_fNeed <> _fNeed) OR ((_fNeed - _fNeed) <> (_fNeed - _fNeed)) THEN _bOut := FALSE; END_IF
IF (_fDev <> _fDev) OR ((_fDev - _fDev) <> (_fDev - _fDev)) THEN _bOut := FALSE; END_IF

(*--- 段 8｜出口统一裁决：三集合并集，唯一出口赋值段（R19/R22/R23） ---*)
IF _bFin AND _bDom AND _bMid AND _bOut THEN
    fReturnNeed := LIMIT(DL_LVB_ZERO, _fNeed, DL_LVB_NEED_MAX);         // 回气需求限幅下发
    fPressDev   := LIMIT(-DL_LVB_DEV_MAX, _fDev, DL_LVB_DEV_MAX);       // 压力偏差限幅下发
    bValid      := TRUE;                                                // 本拍结果可信
    FC_DL_LngVaporReturnBalanceCalc := TRUE;                            // 返回值同步置 TRUE
ELSE
    fReturnNeed := 0.0;   // 故障安全值：回气需求报零，上层按计量失效处理 [Nm3/h]
    fPressDev   := 0.0;   // 故障安全值：偏差报零，上层须由 bValid 拦截 [kPa]
    bValid      := FALSE; // 故障安全值：标志置 FALSE / Fail-safe FALSE
    FC_DL_LngVaporReturnBalanceCalc := FALSE;                           // 返回值同步置 FALSE
END_IF;
END_FUNCTION
