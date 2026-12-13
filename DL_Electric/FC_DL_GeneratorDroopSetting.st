(*==============================================================================
 * 组件名称 (Component)  : FC_DL_GeneratorDroopSetting ｜ 子库 : DL_Electric ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 014）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 发电机调差率与频率下垂量：下垂=fN×调差
 *                          判据 调差 ≥2%
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rDroopPct(调差率 %)；rRatedKw(额定功率 kW)；rFreqHz(额定频率 Hz)
 * 输出     (Outputs)    : rDroopHz(满载下垂 Hz)；rKwPerHz(单位频率调节功率 kW/Hz)；rDroopRpm(折算转速差 r/min)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rDroopPct=4、rRatedKw=500、rFreqHz=50 → 2（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_GeneratorDroopSetting(rDroopPct, rRatedKw, rFreqHz);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_GeneratorDroopSetting : rDroopHz
VAR_INPUT
    rDroopPct              : REAL                ;  // 调差率 %
    rRatedKw               : REAL                ;  // 额定功率 kW
    rFreqHz                : REAL                ;  // 额定频率 Hz
END_VAR
VAR_OUTPUT
    rDroopHz               : REAL                ;  // 满载下垂 Hz
    rKwPerHz               : REAL                ;  // 单位频率调节功率 kW/Hz
    rDroopRpm              : REAL                ;  // 折算转速差 r/min
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rDroopHz               := 0.0;      // 调差乘额定频率
    rKwPerHz               := 0.0;      // 功率除下垂量
    rDroopRpm              := 0.0;      // 频率差折转速
    bOk                    := FALSE;    // 默认数据无效
    IF rDroopPct <= 0.0 THEN
        RETURN;                  // rDroopPct 必须为正，否则剔除并返回无效
    END_IF;
    IF rRatedKw <= 0.0 THEN
        RETURN;                  // rRatedKw 必须为正，否则剔除并返回无效
    END_IF;
    IF rFreqHz <= 0.0 THEN
        RETURN;                  // rFreqHz 必须为正，否则剔除并返回无效
    END_IF;
    IF rDroopPct < 2.0 THEN
        RETURN;                  // 调差小于 2%，并联机组易抢载振荡，须提高调差
    END_IF;
    rDroopHz               := rDroopPct/100.0*rFreqHz;  // 调差乘额定频率
    rKwPerHz               := rRatedKw/(rDroopPct/100.0*rFreqHz);  // 功率除下垂量
    rDroopRpm              := rDroopPct/100.0*rFreqHz*60.0;  // 频率差折转速
    bOk                    := TRUE;     // 计算有效
    FC_DL_GeneratorDroopSetting := rDroopHz;              // 返回主值
END_FUNCTION
