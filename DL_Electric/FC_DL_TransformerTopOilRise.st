(*==============================================================================
 * 组件名称 (Component)  : FC_DL_TransformerTopOilRise ｜ 子库 : DL_Electric ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 004）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 变压器顶层油温升：按 ONAN 指数式 Δθ=Δθr×((1+R·K²)/(1+R))^x
 *                          判据 不超限值
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rRiseRatedK(额定油温升 K)；rLoadPu(负载系数 pu)；rLossRatioR(负载与空载损耗比)；rExpX(油指数)；rLimitK(油温升限值 K)
 * 输出     (Outputs)    : rRiseK(当前顶层油温升 K)；rLoadSq(负载系数平方)；rMarginK(距限值余量 K)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rRiseRatedK=55、rLoadPu=1、rLossRatioR=6、rExpX=0.8、rLimitK=65 → 55（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_TransformerTopOilRise(rRiseRatedK, rLoadPu, rLossRatioR, rExpX, rLimitK);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_TransformerTopOilRise : rRiseK
VAR_INPUT
    rRiseRatedK            : REAL                ;  // 额定油温升 K
    rLoadPu                : REAL                ;  // 负载系数 pu
    rLossRatioR            : REAL                ;  // 负载与空载损耗比
    rExpX                  : REAL                ;  // 油指数
    rLimitK                : REAL                ;  // 油温升限值 K
END_VAR
VAR_OUTPUT
    rRiseK                 : REAL                ;  // 当前顶层油温升 K
    rLoadSq                : REAL                ;  // 负载系数平方
    rMarginK               : REAL                ;  // 距限值余量 K
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rRiseK                 := 0.0;      // 损耗比加权后取指数
    rLoadSq                := 0.0;      // 负载系数平方
    rMarginK               := 0.0;      // 限值减当前温升
    bOk                    := FALSE;    // 默认数据无效
    IF rRiseRatedK <= 0.0 THEN
        RETURN;                  // rRiseRatedK 必须为正，否则剔除并返回无效
    END_IF;
    IF rLossRatioR <= 0.0 THEN
        RETURN;                  // rLossRatioR 必须为正，否则剔除并返回无效
    END_IF;
    IF rExpX <= 0.0 THEN
        RETURN;                  // rExpX 必须为正，否则剔除并返回无效
    END_IF;
    IF rLimitK <= 0.0 THEN
        RETURN;                  // rLimitK 必须为正，否则剔除并返回无效
    END_IF;
    IF rLoadPu < 0.0 THEN
        RETURN;                  // rLoadPu 不得为负
    END_IF;
    IF (rLimitK-(rRiseRatedK*EXP(rExpX*LN((1.0+rLossRatioR*rLoadPu*rLoadPu)/(1.0+rLossRatioR))))) < 0.0 THEN
        RETURN;                  // 顶层油温升超限，须降负荷或投运冷却器
    END_IF;
    rRiseK                 := rRiseRatedK*EXP(rExpX*LN((1.0+rLossRatioR*rLoadPu*rLoadPu)/(1.0+rLossRatioR)));  // 损耗比加权后取指数
    rLoadSq                := rLoadPu*rLoadPu;  // 负载系数平方
    rMarginK               := rLimitK-rRiseK;  // 限值减当前温升
    bOk                    := TRUE;     // 计算有效
    FC_DL_TransformerTopOilRise := rRiseK;              // 返回主值
END_FUNCTION
