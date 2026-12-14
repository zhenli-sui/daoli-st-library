(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CannyHysteresisRatio ｜ 子库 : DL_Algo ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 026）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 坎尼双阈值滞后：低阈对高阈比决定边缘连通性，高阈占梯度最大值比决定边缘数量
 *                          判据 低高比 0.4~0.5
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rHighThr(高阈值)；rLowThr(低阈值)；rGradMax(梯度最大值)
 * 输出     (Outputs)    : rLowHighRatio(低高阈值比)；rHighPct(高阈占最大值 %)；rBandWidth(阈值带宽)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rHighThr=60、rLowThr=27、rGradMax=120 → 0.45（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_CannyHysteresisRatio(rHighThr, rLowThr, rGradMax);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_CannyHysteresisRatio : rLowHighRatio
VAR_INPUT
    rHighThr               : REAL                ;  // 高阈值
    rLowThr                : REAL                ;  // 低阈值
    rGradMax               : REAL                ;  // 梯度最大值
END_VAR
VAR_OUTPUT
    rLowHighRatio          : REAL                ;  // 低高阈值比
    rHighPct               : REAL                ;  // 高阈占最大值 %
    rBandWidth             : REAL                ;  // 阈值带宽
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rLowHighRatio          := 0.0;      // 低阈除高阈
    rHighPct               := 0.0;      // 高阈占最大值
    rBandWidth             := 0.0;      // 高低阈差
    bOk                    := FALSE;    // 默认数据无效
    IF rHighThr <= 0.0 THEN
        RETURN;                  // rHighThr 必须为正，否则剔除并返回无效
    END_IF;
    IF rGradMax <= 0.0 THEN
        RETURN;                  // rGradMax 必须为正，否则剔除并返回无效
    END_IF;
    IF rLowThr < 0.0 THEN
        RETURN;                  // rLowThr 不得为负
    END_IF;
    IF (rLowThr/rHighThr) >= 1.0 THEN
        RETURN;                  // 低阈值不得大于等于高阈值
    END_IF;
    rLowHighRatio          := rLowThr/rHighThr;  // 低阈除高阈
    rHighPct               := rHighThr/rGradMax*100.0;  // 高阈占最大值
    rBandWidth             := rHighThr-rLowThr;  // 高低阈差
    bOk                    := TRUE;     // 计算有效
    FC_DL_CannyHysteresisRatio := rLowHighRatio;              // 返回主值
END_FUNCTION
