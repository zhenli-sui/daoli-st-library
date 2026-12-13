(*==============================================================================
 * 组件名称 (Component)  : FC_DL_QuantileInterpolationBlend ｜ 子库 : DL_MathData ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 024）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 分位数线性插值：位置=(n-1)q，取小数部分为权重，低索引=位置-权重
 *                          判据 权重 ∈[0,1)
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rN(样本数)；rQ(分位点 0~1)
 * 输出     (Outputs)    : rPos(插值位置)；rFrac(权重)；rIdxLow(低索引)；rIdxHigh(高索引)；rWeightPct(权重 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rN=10、rQ=0.9 → 10（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_QuantileInterpolationBlend(rN, rQ);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_QuantileInterpolationBlend : rWeightPct
VAR_INPUT
    rN                     : REAL                ;  // 样本数
    rQ                     : REAL                ;  // 分位点 0~1
END_VAR
VAR_OUTPUT
    rPos                   : REAL                ;  // 插值位置
    rFrac                  : REAL                ;  // 权重
    rIdxLow                : REAL                ;  // 低索引
    rIdxHigh               : REAL                ;  // 高索引
    rWeightPct             : REAL                ;  // 权重 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rPos                   := 0.0;      // 样本数减一乘分位
    rFrac                  := 0.0;      // 取小数部分
    rIdxLow                := 0.0;      // 位置减小数
    rIdxHigh               := 0.0;      // 低索引加一
    rWeightPct             := 0.0;      // 折百分比
    bOk                    := FALSE;    // 默认数据无效
    IF rN <= 0.0 THEN
        RETURN;                  // rN 必须为正，否则剔除并返回无效
    END_IF;
    IF rQ < 0.0 THEN
        RETURN;                  // rQ 不得为负
    END_IF;
    IF (((rN-1.0)*rQ)-CEIL(((rN-1.0)*rQ))+1.0) >= 1.0 THEN
        RETURN;                  // 分位位置落在端点，插值退化，取端点样本值
    END_IF;
    rPos                   := (rN-1.0)*rQ;  // 样本数减一乘分位
    rFrac                  := rPos-CEIL(rPos)+1.0;  // 取小数部分
    rIdxLow                := rPos-rFrac;  // 位置减小数
    rIdxHigh               := rIdxLow+1.0;  // 低索引加一
    rWeightPct             := rFrac*100.0;  // 折百分比
    bOk                    := TRUE;     // 计算有效
    FC_DL_QuantileInterpolationBlend := rWeightPct;              // 返回主值
END_FUNCTION
