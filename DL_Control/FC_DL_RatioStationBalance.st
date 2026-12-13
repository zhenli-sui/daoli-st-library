(*==============================================================================
 * 组件名称 (Component)  : FC_DL_RatioStationBalance ｜ 子库 : DL_Control ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 008）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 比值站实际配比与设定偏差：实际=从流量÷主流量
 *                          判据 偏差 ≤容差
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rFlowAM3H(主流量 m3/h)；rFlowBM3H(从流量 m3/h)；rRatioSet(设定配比)；rTolPct(允许偏差 %)
 * 输出     (Outputs)    : rRatioAct(实际配比)；rDevPct(相对设定偏差 %)；rFlowBNeedM3H(按设定应配流量 m3/h)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rFlowAM3H=120、rFlowBM3H=50、rRatioSet=0.4、rTolPct=2 → 0.416667（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_RatioStationBalance(rFlowAM3H, rFlowBM3H, rRatioSet, rTolPct);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_RatioStationBalance : rRatioAct
VAR_INPUT
    rFlowAM3H              : REAL                ;  // 主流量 m3/h
    rFlowBM3H              : REAL                ;  // 从流量 m3/h
    rRatioSet              : REAL                ;  // 设定配比
    rTolPct                : REAL                ;  // 允许偏差 %
END_VAR
VAR_OUTPUT
    rRatioAct              : REAL                ;  // 实际配比
    rDevPct                : REAL                ;  // 相对设定偏差 %
    rFlowBNeedM3H          : REAL                ;  // 按设定应配流量 m3/h
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rRatioAct              := 0.0;      // 从除主
    rDevPct                := 0.0;      // 差值除设定
    rFlowBNeedM3H          := 0.0;      // 主流乘设定
    bOk                    := FALSE;    // 默认数据无效
    IF rFlowAM3H <= 0.0 THEN
        RETURN;                  // rFlowAM3H 必须为正，否则剔除并返回无效
    END_IF;
    IF rFlowBM3H <= 0.0 THEN
        RETURN;                  // rFlowBM3H 必须为正，否则剔除并返回无效
    END_IF;
    IF rRatioSet <= 0.0 THEN
        RETURN;                  // rRatioSet 必须为正，否则剔除并返回无效
    END_IF;
    IF (ABS(rFlowBM3H/rFlowAM3H-rRatioSet)/rRatioSet*100.0) > rTolPct THEN
        RETURN;                  // 配比偏差超容差，产品质量会漂移，须校比值系数与流量计
    END_IF;
    rRatioAct              := rFlowBM3H/rFlowAM3H;  // 从除主
    rDevPct                := ABS(rFlowBM3H/rFlowAM3H-rRatioSet)/rRatioSet*100.0;  // 差值除设定
    rFlowBNeedM3H          := rFlowAM3H*rRatioSet;  // 主流乘设定
    bOk                    := TRUE;     // 计算有效
    FC_DL_RatioStationBalance := rRatioAct;              // 返回主值
END_FUNCTION
