(*==============================================================================
 * 组件名称 (Component)  : FC_DL_MineMethaneDilutionAirCalc
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·矿山井下通风
 * 功能 (Function)       :
 *   按瓦斯（或 CO）绝对涌出量计算稀释风量，并给出混合后浓度与超标裕度。
 *   ① 公式的分子是「绝对涌出量」而非「浓度」：把 0.5% 的浓度值直接代进
 *      Q=V*100/(C-C0) 会得到 50 倍荒谬风量；必须先用风量与浓度反求绝对量；
 *   ② 分母是「允许浓度 − 入流浓度」，入流本身含 0.02%~0.1% 的残量，
 *      忽略它会让回风恰好卡在临界值上，传感器一抖就报警；
 *   ③ 允许浓度按回风与工作面取严：工作面 0.8%，回风 1.0%，本件取调用方给的值，
 *      但输出 bTight 提示是否低于 1.0%（低于即按工作面口径）。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据《煤矿安全规程》(2016) 第 135 条
 *                         （瓦斯稀释风量）与第 139 条（采掘工作面风流中瓦斯浓度上限）；
 *                         AQ 1028-2006 第 5.2 节（监控系统断电浓度阈值）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；REAL 需 IEEE754
 * 接口约定 (Contract)   : 风量 m³/min，浓度 %，涌出量 m³/min
 * 轮次 (Round)          : AUTHOR-R140 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN ] rGasFlow     : REAL ｜ 绝对瓦斯涌出量 m³/min
// [IN ] rAllowConc   : REAL ｜ 允许浓度 %（工作面 0.8，回风 1.0）
// [IN ] rIntakeConc  : REAL ｜ 入风流浓度 %
// [IN ] rUnevenK     : REAL ｜ 涌出不均衡系数 1.3~2.0
// [IN ] rCurrentAir  : REAL ｜ 当前实际风量 m³/min（用于算实际浓度，可填 0）
// [OUT] rDilutionAir : REAL ｜ 所需稀释风量 m³/min
// [OUT] rMixedConc   : REAL ｜ 当前风量下的混合浓度 %
// [OUT] rMargin      : REAL ｜ 裕度 = 允许 − 混合（负值为超标）
// [OUT] bTight       : BOOL ｜ 允许浓度 < 1.0%（按工作面口径）
// [OUT] bOver        : BOOL ｜ 当前风量下浓度已超允许值
// [OUT] bBad         : BOOL ｜ 入参非法
// [RET] 可用         : BOOL（非 bBad）
// 计算口径 / formula: Q = Qg*K*100/(Callow-Cintake)；Cmix = Cintake + Qg*100/Qcur
// 调用示例 / usage:
//   bOk := FC_DL_MineMethaneDilutionAirCalc(rGasFlow := 3.2, rAllowConc := 0.8,
//            rIntakeConc := 0.02, rUnevenK := 1.5, rCurrentAir := 1200.0,
//            rDilutionAir => rQ, rMixedConc => rC, rMargin => rMg,
//            bTight => bT, bOver => bO, bBad => bB);
// 扫描周期 / scan:  每 5 s 与瓦斯监测同步计算；涌出量突变时立即重算
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_MineMethaneDilutionAirCalc : BOOL
VAR_INPUT
    rGasFlow    : REAL;   // 绝对涌出量 / Absolute gas emission
    rAllowConc  : REAL;   // 允许浓度 / Allowable concentration
    rIntakeConc : REAL;   // 入流浓度 / Intake concentration
    rUnevenK    : REAL;   // 不均衡系数 / Unevenness factor
    rCurrentAir : REAL;   // 当前风量 / Current airflow
END_VAR
VAR_OUTPUT
    rDilutionAir : REAL;   // 稀释风量 / Dilution airflow
    rMixedConc   : REAL;   // 混合浓度 / Mixed concentration
    rMargin      : REAL;   // 浓度裕度 / Concentration margin
    bTight       : BOOL;   // 工作面口径 / Working face criterion
    bOver        : BOOL;   // 已超标 / Over limit
    bBad         : BOOL;   // 入参非法 / Bad input
END_VAR
VAR CONSTANT
    DL_FACE_LIMIT : REAL := 1.0;   // 回风上限 %
END_VAR

FC_DL_MineMethaneDilutionAirCalc := FALSE;
rDilutionAir := 0.0; rMixedConc := 0.0; rMargin := 0.0;
bTight := FALSE; bOver := FALSE; bBad := FALSE;

// 段 1｜入参校验：浓度差必须为正，风量可为 0 但不可为负
IF (rGasFlow < 0.0) OR (rAllowConc <= rIntakeConc) OR (rUnevenK < 1.0) OR
   (rCurrentAir < 0.0) THEN
    bBad := TRUE;
    RETURN;
END_IF;

// 段 2｜稀释风量：分子为绝对量×100（%→体积比），分母为浓度差
rDilutionAir := rGasFlow * rUnevenK * 100.0 / (rAllowConc - rIntakeConc);

// 段 3｜当前风量下的混合浓度；风量为 0 时不参与计算（无意义，置 0 并标超标）
IF rCurrentAir > 0.0 THEN
    rMixedConc := rIntakeConc + rGasFlow * 100.0 / rCurrentAir;
    rMargin := rAllowConc - rMixedConc;
    bOver := (rMixedConc > rAllowConc);
ELSE
    rMixedConc := 0.0;
    rMargin := 0.0;
    bOver := TRUE;
END_IF;

// 段 4｜口径提示：低于 1.0% 即为工作面口径
bTight := (rAllowConc < DL_FACE_LIMIT);

FC_DL_MineMethaneDilutionAirCalc := TRUE;
END_FUNCTION
