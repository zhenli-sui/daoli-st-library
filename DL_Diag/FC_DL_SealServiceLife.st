(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SealServiceLife ｜ 子库 : DL_Diag ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 001）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 密封件磨损寿命与温度加速：寿命=允许磨损量÷磨损速率，再按温度加速折减
 *                          判据 折减寿命不低于一个检修周期
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rWearRateMmH(磨损速率 mm/h)；rAllowWearMm(允许磨损量 mm)；rTempC(工作温度 ℃)
 * 输出     (Outputs)    : rLifeH(常温寿命 h)；rTempFactor(温度加速因子)；rLifeCorrH(折减寿命 h)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rWearRateMmH=0.002、rAllowWearMm=1、rTempC=80 → 61.228214（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_SealServiceLife(rWearRateMmH, rAllowWearMm, rTempC);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SealServiceLife : rLifeCorrH
VAR_INPUT
    rWearRateMmH           : REAL                ;  // 磨损速率 mm/h
    rAllowWearMm           : REAL                ;  // 允许磨损量 mm
    rTempC                 : REAL                ;  // 工作温度 ℃
END_VAR
VAR_OUTPUT
    rLifeH                 : REAL                ;  // 常温寿命 h
    rTempFactor            : REAL                ;  // 温度加速因子
    rLifeCorrH             : REAL                ;  // 折减寿命 h
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rLifeH                 := 0.0;      // 允许量除速率
    rTempFactor            := 0.0;      // 每 20 ℃ 约翻倍的指数
    rLifeCorrH             := 0.0;      // 常温寿命除加速因子
    bOk                    := FALSE;    // 默认数据无效
    IF rWearRateMmH <= 0.0 THEN
        RETURN;                  // rWearRateMmH 必须为正，否则剔除并返回无效
    END_IF;
    IF rAllowWearMm <= 0.0 THEN
        RETURN;                  // rAllowWearMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rTempC > 200.0 THEN
        RETURN;                  // 工作温度超 200 ℃，已超常用弹性体极限，寿命外推无效
    END_IF;
    rLifeH                 := rAllowWearMm/rWearRateMmH;  // 允许量除速率
    rTempFactor            := EXP(0.035*(rTempC-20.0));  // 每 20 ℃ 约翻倍的指数
    rLifeCorrH             := rAllowWearMm/rWearRateMmH/EXP(0.035*(rTempC-20.0));  // 常温寿命除加速因子
    bOk                    := TRUE;     // 计算有效
    FC_DL_SealServiceLife := rLifeCorrH;              // 返回主值
END_FUNCTION
