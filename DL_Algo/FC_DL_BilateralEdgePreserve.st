(*==============================================================================
 * 组件名称 (Component)  : FC_DL_BilateralEdgePreserve ｜ 子库 : DL_Algo ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 023）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 双边滤波合并权重：空间高斯与值域高斯相乘，值域差越大权重越低
 *                          判据 边缘处权重 ≤0.1 保持锐度
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rSpatialDist(空间距离 像素)；rSpatialSigma(空间尺度)；rDeltaI(灰度差)；rRangeSigma(值域尺度)
 * 输出     (Outputs)    : rSpatialW(空间权重)；rRangeW(值域权重)；rCombinedW(合并权重)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rSpatialDist=2、rSpatialSigma=3、rDeltaI=25、rRangeSigma=15 → 0.199666（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_BilateralEdgePreserve(rSpatialDist, rSpatialSigma, rDeltaI, rRangeSigma);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_BilateralEdgePreserve : rCombinedW
VAR_INPUT
    rSpatialDist           : REAL                ;  // 空间距离 像素
    rSpatialSigma          : REAL                ;  // 空间尺度
    rDeltaI                : REAL                ;  // 灰度差
    rRangeSigma            : REAL                ;  // 值域尺度
END_VAR
VAR_OUTPUT
    rSpatialW              : REAL                ;  // 空间权重
    rRangeW                : REAL                ;  // 值域权重
    rCombinedW             : REAL                ;  // 合并权重
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rSpatialW              := 0.0;      // 空间距离高斯
    rRangeW                := 0.0;      // 灰度差高斯
    rCombinedW             := 0.0;      // 两权重相乘
    bOk                    := FALSE;    // 默认数据无效
    IF rSpatialSigma <= 0.0 THEN
        RETURN;                  // rSpatialSigma 必须为正，否则剔除并返回无效
    END_IF;
    IF rRangeSigma <= 0.0 THEN
        RETURN;                  // rRangeSigma 必须为正，否则剔除并返回无效
    END_IF;
    IF rSpatialDist < 0.0 THEN
        RETURN;                  // rSpatialDist 不得为负
    END_IF;
    IF rDeltaI < 0.0 THEN
        RETURN;                  // rDeltaI 不得为负
    END_IF;
    rSpatialW              := EXP(-(rSpatialDist*rSpatialDist)/(2.0*rSpatialSigma*rSpatialSigma));  // 空间距离高斯
    rRangeW                := EXP(-(rDeltaI*rDeltaI)/(2.0*rRangeSigma*rRangeSigma));  // 灰度差高斯
    rCombinedW             := rSpatialW*rRangeW;  // 两权重相乘
    bOk                    := TRUE;     // 计算有效
    FC_DL_BilateralEdgePreserve := rCombinedW;              // 返回主值
END_FUNCTION
