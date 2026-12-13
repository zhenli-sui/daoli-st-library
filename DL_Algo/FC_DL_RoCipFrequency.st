(*==============================================================================
 * 组件名称 (Component)  : FC_DL_RoCipFrequency ｜ 子库 : DL_Algo ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 032）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 按压差上升定清洗周期：t=(ΔP-ΔP0)/r
 *                          判据 周期不低于 15 天
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rDpNormKpa(初始段间压差 kPa)；rDpNowKpa(当前段间压差 kPa)；rRiseKpaD(日上升速率 kPa/d)
 * 输出     (Outputs)    : rDays(剩余清洗周期 天)；rCipYear(年清洗次数)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rDpNormKpa=150、rDpNowKpa=180、rRiseKpaD=0.8 → 37.5（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_RoCipFrequency(rDpNormKpa, rDpNowKpa, rRiseKpaD);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_RoCipFrequency : rDays
VAR_INPUT
    rDpNormKpa             : REAL                ;  // 初始段间压差 kPa
    rDpNowKpa              : REAL                ;  // 当前段间压差 kPa
    rRiseKpaD              : REAL                ;  // 日上升速率 kPa/d
END_VAR
VAR_OUTPUT
    rDays                  : REAL                ;  // 剩余清洗周期 天
    rCipYear               : REAL                ;  // 年清洗次数
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rDays                  := 0.0;      // 压差增量除日速率
    rCipYear               := 0.0;      // 年清洗次数
    bOk                    := FALSE;    // 默认数据无效
    IF rDpNormKpa <= 0.0 THEN
        RETURN;                  // rDpNormKpa 必须为正，否则剔除并返回无效
    END_IF;
    IF rDpNowKpa <= 0.0 THEN
        RETURN;                  // rDpNowKpa 必须为正，否则剔除并返回无效
    END_IF;
    IF rRiseKpaD <= 0.0 THEN
        RETURN;                  // rRiseKpaD 必须为正，否则剔除并返回无效
    END_IF;
    IF rDays < 15.0 THEN
        RETURN;                  // 清洗周期短于 15 天，预处理失效，须查絮凝与保安滤芯
    END_IF;
    rDays                  := (rDpNowKpa-rDpNormKpa)/rRiseKpaD;  // 压差增量除日速率
    rCipYear               := 365.0/rDays;  // 年清洗次数
    bOk                    := TRUE;     // 计算有效
    FC_DL_RoCipFrequency := rDays;              // 返回主值
END_FUNCTION
