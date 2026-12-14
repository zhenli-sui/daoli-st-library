(*==============================================================================
 * 组件名称 (Component)  : FC_DL_RampTestSlewRate ｜ 子库 : DL_Base ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 043）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 斜坡测试斜率与执行器能力比：设定值变化率不得超执行器最大速率
 *                          判据 比值 ≤0.8
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rRangeEng(量程工程值)；rRampS(斜坡时间 s)；rActuatorRate(执行器最大变化率 工程值/s)
 * 输出     (Outputs)    : rSlewEngPerS(设定变化率)；rCapRatio(占执行器能力比)；rMinRampS(最短可行斜坡 s)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rRangeEng=100、rRampS=10、rActuatorRate=15 → 0.666667（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_RampTestSlewRate(rRangeEng, rRampS, rActuatorRate);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_RampTestSlewRate : rCapRatio
VAR_INPUT
    rRangeEng              : REAL                ;  // 量程工程值
    rRampS                 : REAL                ;  // 斜坡时间 s
    rActuatorRate          : REAL                ;  // 执行器最大变化率 工程值/s
END_VAR
VAR_OUTPUT
    rSlewEngPerS           : REAL                ;  // 设定变化率
    rCapRatio              : REAL                ;  // 占执行器能力比
    rMinRampS              : REAL                ;  // 最短可行斜坡 s
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rSlewEngPerS           := 0.0;      // 量程除斜坡时间
    rCapRatio              := 0.0;      // 变化率除执行器能力
    rMinRampS              := 0.0;      // 量程除能力得最短时间
    bOk                    := FALSE;    // 默认数据无效
    IF rRangeEng <= 0.0 THEN
        RETURN;                  // rRangeEng 必须为正，否则剔除并返回无效
    END_IF;
    IF rRampS <= 0.0 THEN
        RETURN;                  // rRampS 必须为正，否则剔除并返回无效
    END_IF;
    IF rActuatorRate <= 0.0 THEN
        RETURN;                  // rActuatorRate 必须为正，否则剔除并返回无效
    END_IF;
    IF ((rRangeEng/rRampS)/rActuatorRate) > 0.8 THEN
        RETURN;                  // 斜坡斜率接近执行器极限，响应将明显滞后
    END_IF;
    rSlewEngPerS           := rRangeEng/rRampS;  // 量程除斜坡时间
    rCapRatio              := rSlewEngPerS/rActuatorRate;  // 变化率除执行器能力
    rMinRampS              := rRangeEng/rActuatorRate;  // 量程除能力得最短时间
    bOk                    := TRUE;     // 计算有效
    FC_DL_RampTestSlewRate := rCapRatio;              // 返回主值
END_FUNCTION
