(*==============================================================================
 * 组件名称 (Component)  : FC_DL_NitricAmmoniaSlipCalc
 * 所属子库 (Sublibrary) : DL_Process ｜ 类型 (Type) : FC ｜ 复杂度 (Complexity) : C2
 * 当前版本 (Version)    : 1.0.0        轮次 (Round) : R104 / 工单 WO-R104
 * 兼容性 (Platform)     : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop / Machine Expert
 *                         仅依赖纯 IEC 61131-3 标准元素，零厂商方言
 * 功能描述 (Function)   : SCR 脱硝喷氨摩尔比 NSR 与氨逃逸核算。两出口：
 *                         ① NSR（Normalized Stoichiometric Ratio）—— 喷入氨的摩尔
 *                            流与烟气 NOx 摩尔流之比。SCR 的 NSR 通常压在 0.8 ~ 1.0，
 *                            低于 0.8 脱硝率不够，高于 1.05 逃逸迅速上升且生成硫酸氢铵
 *                            堵塞空预器，是本工段最核心的配比量；
 *                         ② 氨逃逸 —— 过量氨按烟气流量折算成 ppm 干基浓度，供出口
 *                            氨分析仪比对与环保上报。氨不足时逃逸按 0 处理（不欠报）。
 *                         工艺背景：氨逃逸 3 ppm 是行业控制线，超过后硫酸氢铵在
 *                         150 ~ 230 degC 窗口内黏结沉积，空预器阻力会在一周内翻倍。
 * 入参表 (Inputs)       : fNoxIn    塔入口 NOx 浓度 [ppm] 典型 400.0
 *                         fNh3Dosed 喷氨质量流量 [kg/h] 典型 40.8744
 *                         fFlueFlow 烟气流量 [Nm3/h] 典型 112000.0
 * 出参表 (Outputs)      : fNsr 摩尔比 [-] ｜ fSlipPpm 氨逃逸 [ppm] ｜ bValid
 * 单位 (Units)          : 浓度 [ppm] ｜ 质量流量 [kg/h] ｜ 体积流量 [Nm3/h] ｜
 *                         摩尔流量 [kmol/h] ｜ 摩尔比 [-]
 * 手算算例 (Example)    : fNoxIn = 400.0 ppm，fNh3Dosed = 40.8744 kg/h，
 *                         fFlueFlow = 112000.0 Nm3/h，摩尔体积 22.400 Nm3/kmol，
 *                         氨摩尔质量 17.031 kg/kmol
 *                         ① NOx 摩尔流 = 400.0 x 1.0E-6 x 112000.0 / 22.400
 *                            = 44.8000 / 22.4000 = 2.0000 kmol/h
 *                         ② 氨摩尔流 = 40.8744 / 17.031 = 2.4000 kmol/h
 *                         ③ NSR = 2.4000 / 2.0000 = 1.2000
 *                         ④ 过量摩尔流 = 2.4000 - 2.0000 = 0.4000 kmol/h
 *                         ⑤ 逃逸 = 0.4000 x 22.4000 / 112000.0 x 1.0E6
 *                            = 8.9600 / 112000.0 x 1.0E6 = 80.0000 ppm
 *                         ⑥ NSR 与逃逸均在域内 → bValid = TRUE
 *                         备注：摩尔体积取 22.400 Nm3/kmol 为工程近似（标准值 22.414），
 *                         相对偏差 0.06 %，对配比控制无实质影响，头注留档备查。
 * 错误码表 (Codes)      : 本件为 FC，无码输出；入参非有限 / 流量或浓度越域 / 出口非有限
 *                         任一成立即 bValid = FALSE，两出口改写安全值 0.0（逃逸报零会
 *                         放松喷氨联锁，故同时把 bValid 降为 FALSE 由上层按不可信处理）
 * 红线自检 (Redline)    : R19 非有限闸覆盖 3 个实型入参 ∪ 5 个中间量 ∪ 2 个出口量；
 *                         R22 出口只在末尾单点写、主体无 RETURN；R4 NOx 摩尔流先钳到
 *                         >= 1.0E-6 kmol/h 再作分母，烟气流量在域闸内保证 > 0
 * 修订历史 (Revision)   : 2026-12-01  v1.0.0  首版入库 · R104 · F1 族 9/10
 *============================================================================*)
FUNCTION FC_DL_NitricAmmoniaSlipCalc : BOOL
VAR_INPUT
    fNoxIn    : LREAL;   // 塔入口 NOx 浓度 [ppm] / Inlet NOx concentration [ppm]
    fNh3Dosed : LREAL;   // 喷氨质量流量 [kg/h] / Injected ammonia mass flow [kg per hour]
    fFlueFlow : LREAL;   // 烟气流量 [Nm3/h] / Flue gas flow [Nm3 per hour]
END_VAR
VAR_OUTPUT
    fNsr     : LREAL;   // 喷氨摩尔比 [-] / Normalized stoichiometric ratio
    fSlipPpm : LREAL;   // 氨逃逸 [ppm] / Ammonia slip [ppm]
    bValid   : BOOL;    // 结果可信标志 [-] / Result validity flag
END_VAR
VAR
    _fNoxMol   : LREAL := 0.0;   // NOx 摩尔流 [kmol/h] / NOx molar flow [kmol per hour]
    _fNh3Mol   : LREAL := 0.0;   // 氨摩尔流 [kmol/h] / Ammonia molar flow [kmol per hour]
    _fMolDen   : LREAL := 0.0;   // 分母副本（已钳定）[kmol/h] / Clamped denominator [kmol per hour]
    _fNsr      : LREAL := 0.0;   // 摩尔比意图 [-] / NSR intent
    _fExcess   : LREAL := 0.0;   // 过量氨摩尔流 [kmol/h] / Excess ammonia molar flow
    _fSlip     : LREAL := 0.0;   // 逃逸意图 [ppm] / Slip intent [ppm]
    _bFin      : BOOL := FALSE;  // 入参有限性闸 [-] / Input finiteness gate
    _bDom      : BOOL := FALSE;  // 组态域闸 [-] / Configuration domain gate
    _bMid      : BOOL := FALSE;  // 中间量有限性闸 [-] / Intermediate finiteness gate
    _bOut      : BOOL := FALSE;  // 出口有限性闸 [-] / Outlet finiteness gate
END_VAR
VAR CONSTANT
    DL_NAS_VMOL      : LREAL := 22.400;    // 摩尔体积 [Nm3/kmol] / Molar volume [Nm3 per kmol]
    DL_NAS_M_NH3     : LREAL := 17.031;    // 氨摩尔质量 [kg/kmol] / Ammonia molar mass
    DL_NAS_PPM       : LREAL := 1.0E-6;    // ppm 换算系数 [-] / ppm conversion factor
    DL_NAS_PPM_OUT   : LREAL := 1.0E6;     // 逃逸 ppm 换算系数 [-] / Slip ppm conversion factor
    DL_NAS_MOL_FLOOR : LREAL := 1.0E-6;    // 摩尔流分母保护下限 [kmol/h] / Molar flow floor
    DL_NAS_FLOW_MIN  : LREAL := 100.0;     // 烟气流量下限 [Nm3/h] / Flue flow lower bound
    DL_NAS_FLOW_MAX  : LREAL := 1000000.0; // 烟气流量上限 [Nm3/h] / Flue flow upper bound
    DL_NAS_NOX_MAX   : LREAL := 20000.0;   // 入口浓度上限 [ppm] / Inlet concentration ceiling
    DL_NAS_NH3_MAX   : LREAL := 5000.0;    // 喷氨流量上限 [kg/h] / Ammonia dose ceiling
    DL_NAS_NSR_MAX   : LREAL := 5.0;       // NSR 合理上限 [-] / NSR sane ceiling
    DL_NAS_SLIP_MAX  : LREAL := 500.0;     // 逃逸量程上限 [ppm] / Slip range ceiling
    DL_NAS_ZERO      : LREAL := 0.0;       // 零基准 [-] / Zero base
END_VAR

(*--- 段 0｜出口预置安全值：配比量不得以污染值参与喷氨阀给定（R19） ---*)
fNsr     := 0.0;   // NSR 安全值 [-] / Safe NSR
fSlipPpm := 0.0;   // 逃逸安全值 [ppm] / Safe slip
bValid   := FALSE; // 可信标志预置 FALSE / Validity preset FALSE

(*--- 段 1｜入参非有限闸：NaN 自反 + Inf 差值自减双判（R19 / R79） ---*)
_bFin := TRUE;
IF (fNoxIn <> fNoxIn) OR ((fNoxIn - fNoxIn) <> (fNoxIn - fNoxIn)) THEN _bFin := FALSE; END_IF
IF (fNh3Dosed <> fNh3Dosed) OR ((fNh3Dosed - fNh3Dosed) <> (fNh3Dosed - fNh3Dosed)) THEN _bFin := FALSE; END_IF
IF (fFlueFlow <> fFlueFlow) OR ((fFlueFlow - fFlueFlow) <> (fFlueFlow - fFlueFlow)) THEN _bFin := FALSE; END_IF

(*--- 段 2｜组态域闸：浓度、喷氨量、烟气流量必须落在量程内 ---*)
_bDom := TRUE;
IF (fNoxIn < DL_NAS_ZERO) OR (fNoxIn > DL_NAS_NOX_MAX) THEN _bDom := FALSE; END_IF
IF (fNh3Dosed < DL_NAS_ZERO) OR (fNh3Dosed > DL_NAS_NH3_MAX) THEN _bDom := FALSE; END_IF
IF (fFlueFlow < DL_NAS_FLOW_MIN) OR (fFlueFlow > DL_NAS_FLOW_MAX) THEN _bDom := FALSE; END_IF

(*--- 段 3｜意图计算一：两侧换算到摩尔流（同一拍内完成，禁跨拍累积） ---*)
_fNoxMol := fNoxIn * DL_NAS_PPM * fFlueFlow / DL_NAS_VMOL;   // 分母常量 22.400
_fNh3Mol := fNh3Dosed / DL_NAS_M_NH3;

(*--- 段 4｜意图计算二：NSR 与逃逸（分母已钳定 >= 1.0E-6 kmol/h） ---*)
_fMolDen := _fNoxMol;
IF _fMolDen < DL_NAS_MOL_FLOOR THEN _fMolDen := DL_NAS_MOL_FLOOR; END_IF   // R4 除零保护
_fNsr    := _fNh3Mol / _fMolDen;
_fNsr    := LIMIT(DL_NAS_ZERO, _fNsr, DL_NAS_NSR_MAX);
_fExcess := _fNh3Mol - _fNoxMol;
_fSlip   := 0.0;
IF _fExcess > DL_NAS_ZERO THEN
    _fSlip := _fExcess * DL_NAS_VMOL / fFlueFlow * DL_NAS_PPM_OUT;   // 流量已域闸 > 100
END_IF
_fSlip := LIMIT(DL_NAS_ZERO, _fSlip, DL_NAS_SLIP_MAX);

(*--- 段 5｜中间量非有限闸：本拍累积量逐项双判（R19） ---*)
_bMid := TRUE;
IF (_fNoxMol <> _fNoxMol) OR ((_fNoxMol - _fNoxMol) <> (_fNoxMol - _fNoxMol)) THEN _bMid := FALSE; END_IF
IF (_fNh3Mol <> _fNh3Mol) OR ((_fNh3Mol - _fNh3Mol) <> (_fNh3Mol - _fNh3Mol)) THEN _bMid := FALSE; END_IF
IF (_fNsr <> _fNsr) OR ((_fNsr - _fNsr) <> (_fNsr - _fNsr)) THEN _bMid := FALSE; END_IF
IF (_fExcess <> _fExcess) OR ((_fExcess - _fExcess) <> (_fExcess - _fExcess)) THEN _bMid := FALSE; END_IF
IF (_fSlip <> _fSlip) OR ((_fSlip - _fSlip) <> (_fSlip - _fSlip)) THEN _bMid := FALSE; END_IF

(*--- 段 6｜出口量非有限闸：两个模拟出口逐项双判（R19） ---*)
_bOut := TRUE;
IF (_fNsr <> _fNsr) OR ((_fNsr - _fNsr) <> (_fNsr - _fNsr)) THEN _bOut := FALSE; END_IF
IF (_fSlip <> _fSlip) OR ((_fSlip - _fSlip) <> (_fSlip - _fSlip)) THEN _bOut := FALSE; END_IF

(*--- 段 7｜出口统一裁决：三集合并集，唯一出口赋值段（R19/R22/R23） ---*)
IF _bFin AND _bDom AND _bMid AND _bOut THEN
    fNsr     := LIMIT(DL_NAS_ZERO, _fNsr, DL_NAS_NSR_MAX);      // NSR 限幅下发
    fSlipPpm := LIMIT(DL_NAS_ZERO, _fSlip, DL_NAS_SLIP_MAX);    // 逃逸限幅下发
    bValid   := TRUE;                                           // 本拍结果可信
    FC_DL_NitricAmmoniaSlipCalc := TRUE;                        // 返回值同步置 TRUE
ELSE
    fNsr     := 0.0;    // 故障安全值：配比报零，喷氨按最小流量待命 [-] / Fail-safe zero
    fSlipPpm := 0.0;    // 故障安全值：逃逸报零，bValid 已 FALSE 由上层拒收 [ppm] / Fail-safe zero
    bValid   := FALSE;  // 故障安全值：标志置 FALSE / Fail-safe FALSE
    FC_DL_NitricAmmoniaSlipCalc := FALSE;                       // 返回值同步置 FALSE
END_IF;
END_FUNCTION
