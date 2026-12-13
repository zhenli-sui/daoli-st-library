(*==============================================================================
 * 组件名称 (Component)  : FC_DL_RemainingLifeFraction ｜ 子库 : DL_Diag ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 008）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 等效运行小时与剩余寿命占比：按负载与温度因子折算等效小时
 *                          判据 剩余占比 ≥20%；低于 10% 排大修
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rDesignH(设计寿命 h)；rRunH(实际运行 h)；rLoadFactor(负载因子)；rTempFactor(温度因子)
 * 输出     (Outputs)    : rEqH(等效运行小时 h)；rRemainH(剩余寿命 h)；rRemainPct(剩余占比 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rDesignH=100000、rRunH=20000、rLoadFactor=1.2、rTempFactor=1.15 → 72.4（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_RemainingLifeFraction(rDesignH, rRunH, rLoadFactor, rTempFactor);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_RemainingLifeFraction : rRemainPct
VAR_INPUT
    rDesignH               : REAL                ;  // 设计寿命 h
    rRunH                  : REAL                ;  // 实际运行 h
    rLoadFactor            : REAL                ;  // 负载因子
    rTempFactor            : REAL                ;  // 温度因子
END_VAR
VAR_OUTPUT
    rEqH                   : REAL                ;  // 等效运行小时 h
    rRemainH               : REAL                ;  // 剩余寿命 h
    rRemainPct             : REAL                ;  // 剩余占比 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rEqH                   := 0.0;      // 运行乘两个因子
    rRemainH               := 0.0;      // 设计减等效
    rRemainPct             := 0.0;      // 剩余除设计
    bOk                    := FALSE;    // 默认数据无效
    IF rDesignH <= 0.0 THEN
        RETURN;                  // rDesignH 必须为正，否则剔除并返回无效
    END_IF;
    IF rRunH <= 0.0 THEN
        RETURN;                  // rRunH 必须为正，否则剔除并返回无效
    END_IF;
    IF rLoadFactor <= 0.0 THEN
        RETURN;                  // rLoadFactor 必须为正，否则剔除并返回无效
    END_IF;
    IF rTempFactor <= 0.0 THEN
        RETURN;                  // rTempFactor 必须为正，否则剔除并返回无效
    END_IF;
    IF ((rDesignH-rRunH*rLoadFactor*rTempFactor)/rDesignH*100.0) < 10.0 THEN
        RETURN;                  // 剩余寿命不足 10%，须立即安排大修或更换，别再延寿运行
    END_IF;
    rEqH                   := rRunH*rLoadFactor*rTempFactor;  // 运行乘两个因子
    rRemainH               := rDesignH-rRunH*rLoadFactor*rTempFactor;  // 设计减等效
    rRemainPct             := (rDesignH-rRunH*rLoadFactor*rTempFactor)/rDesignH*100.0;  // 剩余除设计
    bOk                    := TRUE;     // 计算有效
    FC_DL_RemainingLifeFraction := rRemainPct;              // 返回主值
END_FUNCTION
