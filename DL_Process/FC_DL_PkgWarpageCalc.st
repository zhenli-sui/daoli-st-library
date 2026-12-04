(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PkgWarpageCalc
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·半导体后道封测
 * 功能 (Function)       :
 *   封装体回流后翘曲（warpage）的一维双材料梁估算。
 *   ① 翘曲由「CTE 失配 × 温差 × 长度² ÷ 厚度」驱动，长度是平方项：
 *      把 15×15 mm 与 35×35 mm 的封装用同一经验值判，会漏判大尺寸基板；
 *   ② 正负号要保留：塑封料 CTE（8~12 ppm/K）低于铜（17），冷却时基板收缩多，
 *      封装呈"笑脸"（四角上翘）；把符号抹掉会让贴装机的预弯方向设反，
 *      反而加剧虚焊；
 *   ③ 本件是一维梁的近似（非有限元），只作趋势与首件预判；量产验收以
 *      JESD22-B112 阴影云纹实测为准，不允许用本件结果替代实测。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 JESD22-B112A（封装翘曲测量
 *                         与阴影云纹法）；Timoshenko《Theory of Elastic Stability》
 *                         第 1 章双金属片曲率公式的梁式简化
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；REAL 需 IEEE754
 * 接口约定 (Contract)   : 长度 mm、CTE ppm/K、温差 K、翘曲 µm
 * 轮次 (Round)          : AUTHOR-R140 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN ] rSpanMm      : REAL ｜ 封装对角线/最长边 mm
// [IN ] rSubThickUm  : REAL ｜ 基板厚度 µm
// [IN ] rCteSubPpm   : REAL ｜ 基板 CTE ppm/K（铜 17、BT 15、陶瓷 7）
// [IN ] rCteMoldPpm  : REAL ｜ 塑封料 CTE ppm/K（8~12）
// [IN ] rDeltaTK     : REAL ｜ 温差 K（回流峰值到室温，典型 200~230）
// [OUT] rWarpageUm : REAL ｜ 估算翘曲 µm（正=四角上翘，负=四角下凹）
// [OUT] rCteMismatch : REAL ｜ CTE 失配 ppm/K
// [OUT] bOverLimit : BOOL ｜ 超 100 µm（常规贴装上限）
// [OUT] bBad       : BOOL ｜ 入参非法
// [RET] 可用       : BOOL（非 bBad）
// 计算口径 / formula: δ = 3*Δα*ΔT*L²/(16*t)（等厚双金属：κ=1.5ΔαΔT/h，δ=κL²/8；t 取单层厚度）
// 调用示例 / usage:
//   bOk := FC_DL_PkgWarpageCalc(rSpanMm := 25.0, rSubThickUm := 400.0,
//            rCteSubPpm := 17.0, rCteMoldPpm := 9.0, rDeltaTK := 215.0,
//            rWarpageUm => rW, rCteMismatch => rD, bOverLimit => bO, bBad => bB);
// 扫描周期 / scan:  新封装设计评估时算一次；换塑封料后重算
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_PkgWarpageCalc : BOOL
VAR_INPUT
    rSpanMm     : REAL;   // 跨度 / Span
    rSubThickUm : REAL;   // 基板厚度 / Substrate thickness
    rCteSubPpm  : REAL;   // 基板 CTE / Substrate CTE
    rCteMoldPpm : REAL;   // 塑封料 CTE / Mold CTE
    rDeltaTK    : REAL;   // 温差 / Delta temperature
END_VAR
VAR_OUTPUT
    rWarpageUm   : REAL;   // 翘曲 / Warpage
    rCteMismatch : REAL;   // CTE 失配 / CTE mismatch
    bOverLimit   : BOOL;   // 超限 / Over limit
    bBad         : BOOL;   // 入参非法 / Bad input
END_VAR
VAR
    rSpanUm : REAL;       // 跨度 µm / Span in µm
    rSubUm  : REAL;       // 基板厚 µm
END_VAR
VAR CONSTANT
    DL_MM_UM   : REAL := 1000.0;   // mm → µm
    DL_LIMIT   : REAL := 100.0;    // 翘曲上限 µm
    DL_K       : REAL := 3.0;      // 分子系数
    DL_DIV     : REAL := 16.0;     // 分母（等厚双金属，不是 4）
END_VAR

FC_DL_PkgWarpageCalc := FALSE;
rWarpageUm := 0.0; rCteMismatch := 0.0; bOverLimit := FALSE; bBad := FALSE;

// 段 1｜入参校验
IF (rSpanMm <= 0.0) OR (rSubThickUm <= 0.0) OR (rCteSubPpm <= 0.0) OR
   (rCteMoldPpm <= 0.0) OR (rDeltaTK <= 0.0) THEN
    bBad := TRUE;
    RETURN;
END_IF;

// 段 2｜统一到 µm：CTE 用 ppm/K = 1e-6/K，与长度相乘后即长度单位
rSpanUm := rSpanMm * DL_MM_UM;
rSubUm := rSubThickUm;

// 段 3｜CTE 失配取带符号差（基板 − 塑封料），保留符号表达弯曲方向
rCteMismatch := rCteSubPpm - rCteMoldPpm;

// 段 4｜等厚双金属近似：δ = 3*Δα*ΔT*L²/(16*t)
//         Δα×1e-6 × ΔT × L² 得 µm 量级，t 同用 µm
rWarpageUm := DL_K * (rCteMismatch * 0.000001) * rDeltaTK * rSpanUm * rSpanUm
              / (DL_DIV * rSubUm);

// 段 5｜限值判定取绝对值
IF rWarpageUm < 0.0 THEN
    bOverLimit := (-rWarpageUm) > DL_LIMIT;
ELSE
    bOverLimit := rWarpageUm > DL_LIMIT;
END_IF;

FC_DL_PkgWarpageCalc := TRUE;
END_FUNCTION
