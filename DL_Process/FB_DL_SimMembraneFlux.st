(*==============================================================================
 * 组件名称 (Component)  : FB_DL_SimMembraneFlux
 * 类型 (Type)           : FB（有状态，过程对象仿真）
 * 目录 (Category)       : DL_Process ｜ 桶 B8 设备工艺测试仿真·过程模型
 * 功能 (Function)       :
 *   超滤/反渗透膜通量仿真：按跨膜压差与总阻力求通量，并用污染阻力累积模型推进
 *   阻力项，输出反洗提示。
 *   ① 通量不是线性跟随压差的：总阻力 R = Rm + Rf 随污染增长，恒压运行时通量
 *      不断衰减，只看压差会误判"系统正常"；
 *   ② 污染阻力按 dRf/dt ∝ J² 累积（滤饼过滤的经典形式），J 越大污染越快，
 *      这条自加速关系是"高压冲洗越洗越差"的原因；
 *   ③ 单位链必须显式：TMP(bar)→Pa 乘 1e5，J(m/s)→L/(m²·h) 乘 3.6e6；
 *      少乘一步就是 6 个数量级的错。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据《膜分离技术手册》第 4 章
 *                         阻力串联模型与滤饼过滤式（Hermia 恒压模型）、
 *                         GB/T 32360 超滤膜性能测试方法（通量单位与温度校正）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL
 * 接口约定 (Contract)   : 压差 bar、粘度 Pa·s、阻力 1/m、步长 s
 * 轮次 (Round)          : AUTHOR-R141 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN ] rTmpBar     : REAL ｜ 跨膜压差（bar）>0
// [IN ] rMuPaS      : REAL ｜ 渗透液粘度（Pa·s），25℃ 水 8.9e-4
// [IN ] rRmInvM     : REAL ｜ 膜本体阻力（1/m），UF 典型 1e13~5e13
// [IN ] rRfInitInvM : REAL ｜ 污染阻力初值（1/m）
// [IN ] rKfoul      : REAL ｜ 污染系数（1/m per (m/s)²/s）
// [IN ] rDtS        : REAL ｜ 步长（s）>0
// [IN ] rBackwashJ  : REAL ｜ 反洗通量阈值（L/m²·h），低于即提示反洗
// [OUT] rJlmh       : REAL ｜ 通量（L/m²·h）
// [OUT] rRfInvM     : REAL ｜ 当前污染阻力（1/m）
// [OUT] rJratio     : REAL ｜ 通量/初始通量比（衰减率）
// [OUT] bBackwash   : BOOL ｜ 建议反洗
// [OUT] bBad        : BOOL ｜ 压差/粘度/阻力非法
// 计算口径 / formula: J = TMP/(μ(Rm+Rf))；J[L/m²h] = J[m/s]×3.6e6；dRf/dt = Kfoul·J²
// 调用示例 / usage:
//   fbMem(rTmpBar := 1.5, rMuPaS := 8.9e-4, rRmInvM := 2.0e13, rRfInitInvM := 1.0e12,
//         rKfoul := 1.0e18, rDtS := 1.0, rBackwashJ := 40.0);
//   IF fbMem.bBackwash THEN bCip := TRUE; END_IF;
// 扫描周期 / scan:  1 s；显式欧拉，污染增长慢，步长不敏感
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；REAL 足够（1e13 量级）
//=============================================================================*)
FUNCTION_BLOCK FB_DL_SimMembraneFlux
VAR_INPUT
    rTmpBar     : REAL;   // 跨膜压差 / TMP
    rMuPaS      : REAL;   // 粘度 / Viscosity
    rRmInvM     : REAL;   // 膜阻力 / Membrane resistance
    rRfInitInvM : REAL;   // 污染阻力初值 / Initial fouling resistance
    rKfoul      : REAL;   // 污染系数 / Fouling coefficient
    rDtS        : REAL;   // 步长 / Step
    rBackwashJ  : REAL;   // 反洗阈值 / Backwash threshold
END_VAR
VAR_OUTPUT
    rJlmh       : REAL;   // 通量 / Flux
    rRfInvM     : REAL;   // 污染阻力 / Fouling resistance
    rJratio     : REAL;   // 衰减比 / Flux ratio
    bBackwash   : BOOL;   // 建议反洗 / Backwash
    bBad        : BOOL;   // 入参非法 / Bad input
END_VAR
VAR
    bInit       : BOOL;   // 初始化 / Initialised
    rRf         : REAL;   // 污染阻力状态 / Fouling state
    rJms        : REAL;   // 通量 m/s / Flux in m/s
    rJ0         : REAL;   // 初始通量 / Initial flux
END_VAR
VAR CONSTANT
    DL_BAR      : REAL := 1.0e5;    // bar→Pa
    DL_LMH      : REAL := 3.6e6;    // m/s→L/(m²·h)
    DL_R_MAX    : REAL := 1.0e17;   // 阻力上限 / Resistance cap
END_VAR

bBad := FALSE;

// 段 1｜入参校验
IF (rTmpBar <= 0.0) OR (rMuPaS <= 0.0) OR (rRmInvM <= 0.0) OR (rDtS <= 0.0) THEN
    bBad := TRUE;
    RETURN;
END_IF;
IF (rRfInitInvM < 0.0) OR (rKfoul < 0.0) THEN
    bBad := TRUE;
    RETURN;
END_IF;

// 段 2｜初值
IF NOT bInit THEN
    rRf := rRfInitInvM;
    rJ0 := rTmpBar * DL_BAR / (rMuPaS * (rRmInvM + rRf));
    bInit := TRUE;
END_IF;

// 段 3｜阻力串联求通量
rJms := rTmpBar * DL_BAR / (rMuPaS * (rRmInvM + rRf));
rJlmh := rJms * DL_LMH;

// 段 4｜污染阻力累积 dRf/dt = Kfoul·J²，超上限夹住（防止数值溢出为 inf）
rRf := rRf + rDtS * rKfoul * rJms * rJms;
IF rRf > DL_R_MAX THEN
    rRf := DL_R_MAX;
END_IF;
rRfInvM := rRf;

// 段 5｜衰减比与反洗提示
IF rJ0 > 0.0 THEN
    rJratio := rJlmh / (rJ0 * DL_LMH);
ELSE
    rJratio := 0.0;
END_IF;
bBackwash := (rJlmh < rBackwashJ);
END_FUNCTION_BLOCK
