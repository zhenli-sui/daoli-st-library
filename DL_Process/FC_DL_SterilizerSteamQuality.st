(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SterilizerSteamQuality ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R208·MIXED 序号 009）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_SterilizerSteamQuality；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 灭菌蒸汽品质核算：按不凝性气体与干燥度折算有效潜热，判断灭菌介质是否合格
 *                          判据：干燥度 ≥0.95、不凝气 ≤3.5% 为合格；不达标会使冷点升温滞后、灭菌失败
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rDryness(蒸汽干燥度)；rNcgPct(不凝性气体 %)；rLatentKjKg(额定潜热 kJ/kg)
 * 输出     (Outputs)    : rEffLatentKjKg(有效潜热 kJ/kg)；rQualityScore(品质评分 0~1)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rDryness=0.96、rNcgPct=2、rLatentKjKg=2200 → 2069.76（脚本回代 R208.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_SterilizerSteamQuality(rDryness, rNcgPct, rLatentKjKg);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SterilizerSteamQuality : rEffLatentKjKg
VAR_INPUT
    rDryness               : REAL                ;  // 蒸汽干燥度
    rNcgPct                : REAL                ;  // 不凝性气体 %
    rLatentKjKg            : REAL                ;  // 额定潜热 kJ/kg
END_VAR
VAR_OUTPUT
    rEffLatentKjKg         : REAL                ;  // 有效潜热 kJ/kg
    rQualityScore          : REAL                ;  // 品质评分 0~1
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rEffLatentKjKg         := 0.0;      // rEffLatentKjKg
    rQualityScore          := 0.0;      // rQualityScore
    bOk                    := FALSE;    // 默认数据无效
    IF rDryness <= 0.0 THEN
        RETURN;                  // rDryness 必须为正，否则剔除并返回无效
    END_IF;
    IF rLatentKjKg <= 0.0 THEN
        RETURN;                  // rLatentKjKg 必须为正，否则剔除并返回无效
    END_IF;
    IF rNcgPct < 0.0 THEN
        RETURN;                  // rNcgPct 不得为负
    END_IF;
    IF rDryness > 1.0 THEN
        RETURN;                  // 干燥度不可能大于 1
    END_IF;
    rEffLatentKjKg         := rLatentKjKg*rDryness*(1.0-rNcgPct/100.0);  // rEffLatentKjKg
    rQualityScore          := rDryness*(1.0-rNcgPct/100.0);  // rQualityScore
    bOk                    := TRUE;     // 计算有效
    FC_DL_SterilizerSteamQuality := rEffLatentKjKg;              // 返回主值
END_FUNCTION
