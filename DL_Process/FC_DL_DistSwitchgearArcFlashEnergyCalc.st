(*==============================================================================
 * 组件名称 (Component)  : FC_DL_DistSwitchgearArcFlashEnergyCalc
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·配电与变电所（开关柜弧闪能量）
 * 功能 (Function)       :
 *   低压开关柜内弧闪入射能量与弧闪边界估算，用于出口处 PPE 等级提示。
 *   这是「进柜前必须知道的一个数」：同样是 25 kA 的柜子，清故障时间从 0.1 s 拖到 0.5 s，
 *   入射能量翻五倍，护具等级直接从 1 级跳到 3 级。本件只做能量与边界的估算，
 *   不做系统建模、不替代持证工程师的弧闪研究（NFPA 70E 明确要求研究由合格人员完成）。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 IEEE 1584-2002（弧闪入射能量
 *                         经验式、K1/K2 系数、距离指数 x、弧闪边界定义）、
 *                         NFPA 70E-2021（PPE 类别与 1.2 cal/cm2 边界判据）、
 *                         GB/T 36291.1 电力安全器具；公式按标准公开形式自实现
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；只用 LOG / EXPT / EXP
 * 接口约定 (Contract)   : 适用范围 0.4~0.6 kV 低压柜（Cf=1.5、x=1.641 为该档默认值），
 *                         中高压需另行取系数，本件不覆盖；距离单位 mm，能量 cal/cm2；
 *                         输出仅作提示，禁止作为唯一依据签发作业票
 * 轮次 (Round)          : AUTHOR-R155 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// 计算口径 / formula（IEEE 1584-2002）:
//   log10(En) = K1 + K2 + 1.081*log10(Ibf) + 0.0011*G
//   E  = Cf * En * (t/0.2) * (610^x / D^x)          入射能量 [cal/cm2]
//   Db = 610 * (Cf*En*(t/0.2)/1.2)^(1/x)            弧闪边界 [mm]（E = 1.2 处）
//   K1 = -0.792(柜内) / -0.555(开放)；K2 = -0.113(接地) / 0(不接地)；x = 1.641
// 调用示例 / usage:
//   rE := FC_DL_DistSwitchgearArcFlashEnergyCalc(rFaultKa := 22.0, rGapMm := 32.0,
//           rDistMm := 455.0, rClearS := 0.15, bInBox := TRUE, bGrounded := TRUE,
//           rEnergyCalCm2 => rEc, rBoundaryMm => rDb, nPpeClass => nPpe,
//           bDanger => bDg);
// 扫描周期 / 按需（整定变更、清故障时间调整、作业票签发前各算一次）
// 运行环境 / env: CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；IEC 61131-3 标准 ST
// 测试状态 / test: 待执行（仅过静态编译闸；结果须与 IEEE 1584 计算表比对后方可用于作业票）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_DistSwitchgearArcFlashEnergyCalc : REAL
VAR_INPUT
    rFaultKa   : REAL;  // 弧闪短路电流（三相，bolted 的 0.85 倍经验值由调用方给）[kA]
    rGapMm     : REAL;  // 电极间隙 [mm]，低压柜典型 10~40
    rDistMm    : REAL;  // 人体到电弧距离 [mm]
    rClearS    : REAL;  // 清故障时间（保护动作 + 断路器分闸）[s]
    bInBox     : BOOL;  // TRUE = 柜内（封闭） / FALSE = 开放
    bGrounded  : BOOL;  // TRUE = 系统接地
END_VAR
VAR_OUTPUT
    rEnergyCalCm2 : REAL;  // 入射能量 [cal/cm2]
    rBoundaryMm   : REAL;  // 弧闪边界 [mm]
    nPpeClass     : INT;   // 0/1/2/3/4 对应 NFPA 70E PPE 类别
    bDanger       : BOOL;  // TRUE = 超过 1.2 cal/cm2，禁止裸手操作
END_VAR
VAR CONSTANT
    DL_K1BOX  : REAL := -0.792;
    DL_K1OPEN : REAL := -0.555;
    DL_K2GND  : REAL := -0.113;
    DL_CF     : REAL := 1.5;      // 低压（<=1 kV）系数
    DL_X      : REAL := 1.641;    // 距离指数（低压 MCC/开关柜）
    DL_REF    : REAL := 610.0;    // 标准参考距离 [mm]
    DL_LIM    : REAL := 1.2;      // 边界能量 [cal/cm2]
    DL_TREF   : REAL := 0.2;      // 标准时间基准 [s]
    DL_EPS    : REAL := 0.0001;
    DL_E4     : REAL := 4.0;      // PPE 2 类上界
    DL_E8     : REAL := 8.0;      // PPE 2 类 / 3 类分界
    DL_E25    : REAL := 25.0;     // PPE 3 类上界
    DL_E40    : REAL := 40.0;     // PPE 4 类上界
END_VAR
VAR
    rK1   : REAL;
    rK2   : REAL;
    rLg   : REAL;
    rEn   : REAL;
    rTf   : REAL;
    rCf   : REAL;
    rBase : REAL;
END_VAR

// 段 1｜预置
rEnergyCalCm2 := 0.0;
rBoundaryMm := 0.0;
nPpeClass := 0;
bDanger := FALSE;

IF (rFaultKa > DL_EPS) AND (rDistMm > DL_EPS) AND (rClearS > 0.0) THEN
    // 段 2｜系数
    IF bInBox THEN
        rK1 := DL_K1BOX;
    ELSE
        rK1 := DL_K1OPEN;
    END_IF;
    IF bGrounded THEN
        rK2 := DL_K2GND;
    ELSE
        rK2 := 0.0;
    END_IF;
    rCf := DL_CF;

    // 段 3｜归一化入射能量（
    rLg := rK1 + rK2 + 1.081 * LOG(rFaultKa) + 0.0011 * rGapMm;
    rEn := EXPT(10.0, rLg);

    // 段 4｜时间与距离修正
    rTf := rClearS / DL_TREF;
    rBase := rCf * rEn * rTf;
    rEnergyCalCm2 := rBase * (EXPT(DL_REF, DL_X) / EXPT(rDistMm, DL_X));

    // 段 5｜弧闪边界（E = 1.2 处反解距离）
    rBoundaryMm := DL_REF * EXPT(rBase / DL_LIM, 1.0 / DL_X);

    // 段 6｜PPE 分级（NFPA 70E 表 130.7(C)(15) 的类别上界）
    IF rEnergyCalCm2 > DL_E25 THEN
        nPpeClass := 4;   // 超 25 已到 4 类上界，超 40 亦归 4 并须专项作业方案
    ELSIF rEnergyCalCm2 > DL_E8 THEN
        nPpeClass := 3;
    ELSIF rEnergyCalCm2 > DL_E4 THEN
        nPpeClass := 2;
    ELSIF rEnergyCalCm2 > DL_LIM THEN
        nPpeClass := 1;
    ELSE
        nPpeClass := 0;
    END_IF;
    bDanger := rEnergyCalCm2 > DL_LIM;
END_IF;

FC_DL_DistSwitchgearArcFlashEnergyCalc := rEnergyCalCm2;
END_FUNCTION
