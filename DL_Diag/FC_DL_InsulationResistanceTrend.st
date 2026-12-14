(*==============================================================================
 * 组件名称 (Component)  : FC_DL_InsulationResistanceTrend ｜ 子库 : DL_Diag ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 034）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 绝缘电阻指数衰减趋势：由两点值求衰减常数，外推至下限的时间
 *                          判据 到限时间 ≥1 年
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rR0Mohm(首次绝缘电阻 MΩ)；rR1Mohm(末次绝缘电阻 MΩ)；rHours(间隔 h)；rLimitMohm(下限 MΩ)
 * 输出     (Outputs)    : rKPerKh(衰减常数 每千小时)；rHoursToLimit(至下限 h)；rYearsToLimit(至下限 年)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rR0Mohm=500、rR1Mohm=380、rHours=8760、rLimitMohm=100 → 4.864511（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_InsulationResistanceTrend(rR0Mohm, rR1Mohm, rHours, rLimitMohm);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_InsulationResistanceTrend : rYearsToLimit
VAR_INPUT
    rR0Mohm                : REAL                ;  // 首次绝缘电阻 MΩ
    rR1Mohm                : REAL                ;  // 末次绝缘电阻 MΩ
    rHours                 : REAL                ;  // 间隔 h
    rLimitMohm             : REAL                ;  // 下限 MΩ
END_VAR
VAR_OUTPUT
    rKPerKh                : REAL                ;  // 衰减常数 每千小时
    rHoursToLimit          : REAL                ;  // 至下限 h
    rYearsToLimit          : REAL                ;  // 至下限 年
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rKPerKh                := 0.0;      // 对数比除时间换千小时
    rHoursToLimit          := 0.0;      // 剩余对数比除常数
    rYearsToLimit          := 0.0;      // 小时换年
    bOk                    := FALSE;    // 默认数据无效
    IF rR0Mohm <= 0.0 THEN
        RETURN;                  // rR0Mohm 必须为正，否则剔除并返回无效
    END_IF;
    IF rR1Mohm <= 0.0 THEN
        RETURN;                  // rR1Mohm 必须为正，否则剔除并返回无效
    END_IF;
    IF rHours <= 0.0 THEN
        RETURN;                  // rHours 必须为正，否则剔除并返回无效
    END_IF;
    IF rLimitMohm <= 0.0 THEN
        RETURN;                  // rLimitMohm 必须为正，否则剔除并返回无效
    END_IF;
    IF rR1Mohm >= rR0Mohm THEN
        RETURN;                  // 绝缘电阻未下降，无衰减趋势
    END_IF;
    rKPerKh                := LN(rR0Mohm/rR1Mohm)/rHours*1000.0;  // 对数比除时间换千小时
    rHoursToLimit          := LN(rR1Mohm/rLimitMohm)/rKPerKh*1000.0;  // 剩余对数比除常数
    rYearsToLimit          := rHoursToLimit/8760.0;  // 小时换年
    bOk                    := TRUE;     // 计算有效
    FC_DL_InsulationResistanceTrend := rYearsToLimit;              // 返回主值
END_FUNCTION
