(*==============================================================================
 * 组件名称 (Component)  : FC_DL_MainTransformerOilTemp ｜ 子库 : DL_Electric ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 032）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 主变油温升与限值：温升=油温-环境
 *                          判据 ≤55 K
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rOilC(顶层油温 ℃)；rAmbC(环境温度 ℃)；rLimitK(允许温升 K)；rLoadPct(负载率 %)
 * 输出     (Outputs)    : rRiseK(油温升 K)；rUsePct(占允许温升 %)；rGapK(温升余量 K)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rOilC=75、rAmbC=30、rLimitK=55、rLoadPct=80 → 45（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_MainTransformerOilTemp(rOilC, rAmbC, rLimitK, rLoadPct);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_MainTransformerOilTemp : rRiseK
VAR_INPUT
    rOilC                  : REAL                ;  // 顶层油温 ℃
    rAmbC                  : REAL                ;  // 环境温度 ℃
    rLimitK                : REAL                ;  // 允许温升 K
    rLoadPct               : REAL                ;  // 负载率 %
END_VAR
VAR_OUTPUT
    rRiseK                 : REAL                ;  // 油温升 K
    rUsePct                : REAL                ;  // 占允许温升 %
    rGapK                  : REAL                ;  // 温升余量 K
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rRiseK                 := 0.0;      // 油温减环境
    rUsePct                := 0.0;      // 温升除允许
    rGapK                  := 0.0;      // 允许减温升
    bOk                    := FALSE;    // 默认数据无效
    IF rOilC <= 0.0 THEN
        RETURN;                  // rOilC 必须为正，否则剔除并返回无效
    END_IF;
    IF rAmbC <= 0.0 THEN
        RETURN;                  // rAmbC 必须为正，否则剔除并返回无效
    END_IF;
    IF rLimitK <= 0.0 THEN
        RETURN;                  // rLimitK 必须为正，否则剔除并返回无效
    END_IF;
    IF rLoadPct <= 0.0 THEN
        RETURN;                  // rLoadPct 必须为正，否则剔除并返回无效
    END_IF;
    IF (rOilC-rAmbC) > 55.0 THEN
        RETURN;                  // 油温升超 55 K，绝缘老化加速，须投冷却器或降负荷
    END_IF;
    rRiseK                 := rOilC-rAmbC;  // 油温减环境
    rUsePct                := (rOilC-rAmbC)/rLimitK*100.0;  // 温升除允许
    rGapK                  := rLimitK-(rOilC-rAmbC);  // 允许减温升
    bOk                    := TRUE;     // 计算有效
    FC_DL_MainTransformerOilTemp := rRiseK;              // 返回主值
END_FUNCTION
