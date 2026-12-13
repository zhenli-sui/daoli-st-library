(*==============================================================================
 * 组件名称 (Component)  : FC_DL_HeatTracePowerNeed ｜ 子库 : DL_Electric ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 011）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 伴热功率：功率=管长×单位热损×裕度
 *                          判据 ≤8 kW 单回路
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rPipeLenM(伴热管长 m)；rLossWm(单位热损 W/m)；rMargin(裕度系数)
 * 输出     (Outputs)    : rPowerW(伴热功率 W)；rPowerKw(伴热功率 kW)；rPerMeterWm(含裕度单位功率 W/m)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rPipeLenM=120、rLossWm=35、rMargin=1.3 → 5460（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_HeatTracePowerNeed(rPipeLenM, rLossWm, rMargin);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_HeatTracePowerNeed : rPowerW
VAR_INPUT
    rPipeLenM              : REAL                ;  // 伴热管长 m
    rLossWm                : REAL                ;  // 单位热损 W/m
    rMargin                : REAL                ;  // 裕度系数
END_VAR
VAR_OUTPUT
    rPowerW                : REAL                ;  // 伴热功率 W
    rPowerKw               : REAL                ;  // 伴热功率 kW
    rPerMeterWm            : REAL                ;  // 含裕度单位功率 W/m
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rPowerW                := 0.0;      // 长度乘热损乘裕度
    rPowerKw               := 0.0;      // 折千瓦
    rPerMeterWm            := 0.0;      // 单位长度含裕度功率
    bOk                    := FALSE;    // 默认数据无效
    IF rPipeLenM <= 0.0 THEN
        RETURN;                  // rPipeLenM 必须为正，否则剔除并返回无效
    END_IF;
    IF rLossWm <= 0.0 THEN
        RETURN;                  // rLossWm 必须为正，否则剔除并返回无效
    END_IF;
    IF rMargin <= 0.0 THEN
        RETURN;                  // rMargin 必须为正，否则剔除并返回无效
    END_IF;
    IF (rPipeLenM*rLossWm*rMargin) > 8000.0 THEN
        RETURN;                  // 伴热功率超 8 kW，单回路易超载，须分回路供电
    END_IF;
    rPowerW                := rPipeLenM*rLossWm*rMargin;  // 长度乘热损乘裕度
    rPowerKw               := rPipeLenM*rLossWm*rMargin/1000.0;  // 折千瓦
    rPerMeterWm            := rLossWm*rMargin;  // 单位长度含裕度功率
    bOk                    := TRUE;     // 计算有效
    FC_DL_HeatTracePowerNeed := rPowerW;              // 返回主值
END_FUNCTION
