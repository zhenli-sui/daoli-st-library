(*==============================================================================
 * 组件名称 (Component)  : FB_DL_SimFlashDrum
 * 类型 (Type)           : FB（有状态，过程对象仿真）
 * 目录 (Category)       : DL_Process ｜ 桶 B8 设备工艺测试仿真·过程模型
 * 功能 (Function)       :
 *   绝热闪蒸罐气化率仿真：按等焓节流求气化率 x，输出汽/液两相流量与"湿蒸汽"判据。
 *   ① 气化率不是按温差或压力算的，而是**等焓**：x = (h_feed − h_liq)/(h_vap − h_liq)，
 *      用温差反算在近临界区误差可达 30%；
 *   ② h_vap ≤ h_liq（数据错或压力超出适用范围）时必须判坏值：分母趋零会让 x 冲出
 *      [0,1]，直接驱动下游控制阀到极限；
 *   ③ x 必须夹在 [0,1]：进料已是过热蒸汽则 x=1，已是过冷液则 x=0，这两端是物理
 *      真实状态而不是错误，不能报 bBad。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据《化工热力学》（化工出版社）
 *                         第 5 章 等焓节流与闪蒸计算、IAPWS-IF97 第 4 区（饱和线
 *                         焓值）取值口径、TEMA 附录（闪蒸罐工艺计算惯例）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL
 * 接口约定 (Contract)   : 比焓 kJ/kg、流量 kg/s；状态量随进料即时更新（无积分）
 * 轮次 (Round)          : AUTHOR-R141 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN ] rHfeedKjKg : REAL ｜ 进料比焓（kJ/kg）
// [IN ] rHliqKjKg  : REAL ｜ 闪蒸压力下饱和液比焓（kJ/kg）
// [IN ] rHvapKjKg  : REAL ｜ 闪蒸压力下饱和汽比焓（kJ/kg）
// [IN ] rFeedKgS   : REAL ｜ 进料质量流量（kg/s）>0
// [OUT] rVapFrac   : REAL ｜ 气化率 x（0..1）
// [OUT] rVapKgS    : REAL ｜ 闪蒸汽流量（kg/s）
// [OUT] rLiqKgS    : REAL ｜ 闪蒸液流量（kg/s）
// [OUT] bSuperheat : BOOL ｜ 进料已全为汽（x 被夹到 1）
// [OUT] bSubcool   : BOOL ｜ 进料未闪蒸（x 被夹到 0）
// [OUT] bBad       : BOOL ｜ 焓数据颠倒 / 流量非正
// 计算口径 / formula: x = (Hf − Hl)/(Hv − Hl)，夹取 [0,1]；Vap = x·F，Liq = (1−x)·F
// 调用示例 / usage:
//   fbFlash(rHfeedKjKg := 2100.0, rHliqKjKg := 762.0, rHvapKjKg := 2778.0, rFeedKgS := 3.5);
//   rSteam := fbFlash.rVapKgS; bWet := fbFlash.bSubcool;
// 扫描周期 / scan:  100 ms~1 s；纯代数式，无状态保持
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
//=============================================================================*)
FUNCTION_BLOCK FB_DL_SimFlashDrum
VAR_INPUT
    rHfeedKjKg : REAL;    // 进料焓 / Feed enthalpy
    rHliqKjKg  : REAL;    // 饱和液焓 / Saturated liquid enthalpy
    rHvapKjKg  : REAL;    // 饱和汽焓 / Saturated vapour enthalpy
    rFeedKgS   : REAL;    // 进料流量 / Feed flow
END_VAR
VAR_OUTPUT
    rVapFrac   : REAL;    // 气化率 / Vapour fraction
    rVapKgS    : REAL;    // 汽流量 / Vapour flow
    rLiqKgS    : REAL;    // 液流量 / Liquid flow
    bSuperheat : BOOL;    // 全汽 / All vapour
    bSubcool   : BOOL;    // 未闪蒸 / No flash
    bBad       : BOOL;    // 入参非法 / Bad input
END_VAR
VAR
    rSpan      : REAL;    // 汽化潜热 / Latent heat span
    rX         : REAL;    // 气化率 / Vapour fraction
END_VAR
VAR CONSTANT
    DL_SPAN_MIN : REAL := 1.0;   // 潜热最小有效值 / Min latent heat
END_VAR

bBad := FALSE;
bSuperheat := FALSE;
bSubcool := FALSE;

// 段 1｜入参校验：潜热跨度是分母，必须显著大于 0
IF rFeedKgS <= 0.0 THEN
    bBad := TRUE;
    RETURN;
END_IF;
rSpan := rHvapKjKg - rHliqKjKg;
IF rSpan < DL_SPAN_MIN THEN
    bBad := TRUE;
    RETURN;
END_IF;

// 段 2｜等焓气化率
rX := (rHfeedKjKg - rHliqKjKg) / rSpan;

// 段 3｜两端夹取（过热/过冷是真实状态，不是坏值）
IF rX >= 1.0 THEN
    rX := 1.0;
    bSuperheat := TRUE;
ELSIF rX <= 0.0 THEN
    rX := 0.0;
    bSubcool := TRUE;
END_IF;

// 段 4｜两相流量
rVapFrac := rX;
rVapKgS := rX * rFeedKgS;
rLiqKgS := (1.0 - rX) * rFeedKgS;
END_FUNCTION_BLOCK
