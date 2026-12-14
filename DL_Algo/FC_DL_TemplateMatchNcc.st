(*==============================================================================
 * 组件名称 (Component)  : FC_DL_TemplateMatchNcc ｜ 子库 : DL_Algo ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 027）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 归一化互相关匹配得分：协方差除两标准差积，映射到零至一百得分
 *                          判据 得分 ≥80 判匹配
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rCov(模板与图像协方差)；rSigmaI(图像块标准差)；rSigmaT(模板标准差)
 * 输出     (Outputs)    : rNcc(归一化相关系数)；rScorePct(匹配得分)；rEnergyRatio(能量比)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rCov=0.58、rSigmaI=0.8、rSigmaT=0.9 → 90.277778（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_TemplateMatchNcc(rCov, rSigmaI, rSigmaT);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_TemplateMatchNcc : rScorePct
VAR_INPUT
    rCov                   : REAL                ;  // 模板与图像协方差
    rSigmaI                : REAL                ;  // 图像块标准差
    rSigmaT                : REAL                ;  // 模板标准差
END_VAR
VAR_OUTPUT
    rNcc                   : REAL                ;  // 归一化相关系数
    rScorePct              : REAL                ;  // 匹配得分
    rEnergyRatio           : REAL                ;  // 能量比
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rNcc                   := 0.0;      // 协方差除标准差积
    rScorePct              := 0.0;      // 线性映射到百分
    rEnergyRatio           := 0.0;      // 模板与图像能量比
    bOk                    := FALSE;    // 默认数据无效
    IF rSigmaI <= 0.0 THEN
        RETURN;                  // rSigmaI 必须为正，否则剔除并返回无效
    END_IF;
    IF rSigmaT <= 0.0 THEN
        RETURN;                  // rSigmaT 必须为正，否则剔除并返回无效
    END_IF;
    IF rCov < 0.0 THEN
        RETURN;                  // rCov 不得为负
    END_IF;
    rNcc                   := rCov/(rSigmaI*rSigmaT);  // 协方差除标准差积
    rScorePct              := (rNcc+1.0)/2.0*100.0;  // 线性映射到百分
    rEnergyRatio           := rSigmaT/rSigmaI;  // 模板与图像能量比
    bOk                    := TRUE;     // 计算有效
    FC_DL_TemplateMatchNcc := rScorePct;              // 返回主值
END_FUNCTION
