(*==============================================================================
 * 组件名称 (Component)  : FB_DL_SimShellTubeHx
 * 类型 (Type)           : FB（有状态，过程对象仿真）
 * 目录 (Category)       : DL_Process ｜ 桶 B8 设备工艺测试仿真·过程模型
 * 功能 (Function)       :
 *   管壳式换热器集总参数动态模型（逆流）：按能量平衡推进冷热两侧出口温度，
 *   输出热负荷与对数平均温差，供控制回路整定与仿真产线使用。
 *   ① 换热是"两侧互相牵制"的：把出口温度写成单侧代数式（Th_out = Th_in − Q/Wh）
 *      在冷侧流量变化时会给出错误稳态，必须两侧同时解；
 *   ② ΔT1 ≈ ΔT2 时对数平均温差公式会除零/溢出，本件在比值接近 1 时切算术平均
 *      （误差 <1%），这是数值稳定而非工程近似；
 *   ③ 热容项 C = 持液质量 × cp 决定时间常数，取 0 会退化成代数模型（每步直接跳到
 *      稳态），因此 C 必须 >0 才允许积分。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据《换热器设计手册》（TEMA 口径）
 *                         第 3 章 LMTD 法、Incropera《传热学》第 7 版第 11.3 节
 *                         （集总热容动态）；逆流 LMTD 定义见同书式 11.14
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL
 * 接口约定 (Contract)   : 需按固定周期调用；SI 单位（kg/s、kJ/kgK、kW/K、℃、kg）
 * 轮次 (Round)          : AUTHOR-R141 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN ] rMhKgS    : REAL ｜ 热侧质量流量（kg/s）
// [IN ] rCph      : REAL ｜ 热侧比热（kJ/kg·K）
// [IN ] rThIn     : REAL ｜ 热侧进口温度（℃）
// [IN ] rMcKgS    : REAL ｜ 冷侧质量流量（kg/s）
// [IN ] rCpc      : REAL ｜ 冷侧比热（kJ/kg·K）
// [IN ] rTcIn     : REAL ｜ 冷侧进口温度（℃）
// [IN ] rUA       : REAL ｜ 总传热系数×面积（kW/K）>0
// [IN ] rCholdKg  : REAL ｜ 热侧持液质量（kg）>0，决定时间常数
// [IN ] rCcoldKg  : REAL ｜ 冷侧持液质量（kg）>0
// [IN ] rDtS      : REAL ｜ 仿真步长（s）>0
// [IN ] rThOut0   : REAL ｜ 热侧出口初值（℃），首次调用使用
// [IN ] rTcOut0   : REAL ｜ 冷侧出口初值（℃）
// [OUT] rThOut    : REAL ｜ 热侧出口温度（℃）
// [OUT] rTcOut    : REAL ｜ 冷侧出口温度（℃）
// [OUT] rDutyKw   : REAL ｜ 热负荷（kW）
// [OUT] rLmtd     : REAL ｜ 对数平均温差（K）
// [OUT] bInverted : BOOL ｜ 温度交叉（冷侧出口高于热侧进口，模型失配）
// [OUT] bBad      : BOOL ｜ 流量/热容/步长非法
// 计算口径 / formula: Q = UA·LMTD；dTh/dt = (Wh(Th_in−Th) − Q)/Ch；dTc/dt = (Q − Wc(Tc−Tc_in))/Cc
// 调用示例 / usage:
//   fbHx(rMhKgS := 2.0, rCph := 4.18, rThIn := 90.0, rMcKgS := 3.0, rCpc := 4.18, rTcIn := 20.0,
//        rUA := 25.0, rCholdKg := 400.0, rCcoldKg := 600.0, rDtS := 0.5,
//        rThOut0 := 60.0, rTcOut0 := 35.0);
//   rTh := fbHx.rThOut;
// 扫描周期 / scan:  建议 200~500 ms 调用；步长过大会导致显式欧拉发散
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；需 LN 实现
// ============================================================================
FUNCTION_BLOCK FB_DL_SimShellTubeHx
VAR_INPUT
    rMhKgS   : REAL;      // 热侧流量 / Hot flow
    rCph     : REAL;      // 热侧比热 / Hot cp
    rThIn    : REAL;      // 热侧进口 / Hot inlet
    rMcKgS   : REAL;      // 冷侧流量 / Cold flow
    rCpc     : REAL;      // 冷侧比热 / Cold cp
    rTcIn    : REAL;      // 冷侧进口 / Cold inlet
    rUA      : REAL;      // UA 值 / UA
    rCholdKg : REAL;      // 热侧持液 / Hot holdup
    rCcoldKg : REAL;      // 冷侧持液 / Cold holdup
    rDtS     : REAL;      // 步长 / Step
    rThOut0  : REAL;      // 热侧初值 / Hot initial
    rTcOut0  : REAL;      // 冷侧初值 / Cold initial
END_VAR
VAR_OUTPUT
    rThOut   : REAL;      // 热侧出口 / Hot outlet
    rTcOut   : REAL;      // 冷侧出口 / Cold outlet
    rDutyKw  : REAL;      // 热负荷 / Duty
    rLmtd    : REAL;      // 对数平均温差 / LMTD
    bInverted: BOOL;      // 温度交叉 / Crossed
    bBad     : BOOL;      // 入参非法 / Bad input
END_VAR
VAR
    bInit    : BOOL;      // 初始化 / Initialised
    rWh      : REAL;      // 热容流率 / Hot capacity rate
    rWc      : REAL;      // 冷容流率 / Cold capacity rate
    rD1      : REAL;      // 端差 1 / Terminal diff 1
    rD2      : REAL;      // 端差 2 / Terminal diff 2
    rDm      : REAL;      // LMTD / LMTD
    rRatio   : REAL;      // 端差比 / Ratio
    rQ       : REAL;      // 换热量 / Duty
    rCh      : REAL;      // 热容 / Hot capacitance
    rCc      : REAL;      // 冷容 / Cold capacitance
    rTh      : REAL;      // 热侧出口 / Hot outlet state
    rTc      : REAL;      // 冷侧出口 / Cold outlet state
END_VAR
VAR CONSTANT
    DL_MIN_RATIO : REAL := 0.999;   // 切换算术平均的比值 / Switch ratio
    DL_NEG_EPS   : REAL := 0.0001;  // 负端差容差 / Negative eps
END_VAR

bBad := FALSE;
bInverted := FALSE;

// 段 1｜入参校验（含持液与步长，避免退化成代数模型或显式发散）
IF (rMhKgS <= 0.0) OR (rMcKgS <= 0.0) OR (rUA <= 0.0)
   OR (rCholdKg <= 0.0) OR (rCcoldKg <= 0.0) OR (rDtS <= 0.0) THEN
    bBad := TRUE;
    rThOut := rTh;
    rTcOut := rTc;
    RETURN;
END_IF;

// 段 2｜初值（FB 实例零初始化即可用，不依赖构造函数）
IF NOT bInit THEN
    rTh := rThOut0;
    rTc := rTcOut0;
    bInit := TRUE;
END_IF;

rWh := rMhKgS * rCph;
rWc := rMcKgS * rCpc;

// 段 3｜逆流端差：ΔT1 = Th_in − Tc_out，ΔT2 = Th_out − Tc_in
rD1 := rThIn - rTc;
rD2 := rTh - rTcIn;

// 段 4｜端差非正：温度交叉，物理上不可能（说明进口条件或 UA 给错）
IF (rD1 <= DL_NEG_EPS) OR (rD2 <= DL_NEG_EPS) THEN
    bInverted := TRUE;
    rLmtd := 0.0;
    rQ := 0.0;
ELSE
    rRatio := rD1 / rD2;
    IF (rRatio > DL_MIN_RATIO) AND (rRatio < (1.0 / DL_MIN_RATIO)) THEN
        rDm := (rD1 + rD2) / 2.0;       // 端差接近时用算术平均，避免 0/0
    ELSE
        rDm := (rD1 - rD2) / LN(rRatio);
    END_IF;
    rLmtd := rDm;
    rQ := rUA * rDm;
END_IF;

// 段 5｜两侧能量平衡（显式欧拉）；热容 C = 质量 × cp
rCh := rCholdKg * rCph;
rCc := rCcoldKg * rCpc;
rTh := rTh + rDtS * (rWh * (rThIn - rTh) - rQ) / rCh;
rTc := rTc + rDtS * (rQ - rWc * (rTc - rTcIn)) / rCc;

// 段 6｜出口
rThOut := rTh;
rTcOut := rTc;
rDutyKw := rQ;
END_FUNCTION_BLOCK
