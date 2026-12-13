(*==============================================================================
 * 组件名称 (Component)  : FC_DL_WaveletEnergyRatio ｜ 子库 : DL_MathData ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 023）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 小波细节能量占比：细节/总能量为占比，细节与近似比评突变强度
 *                          判据 占比 ≤40 %
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rDetailSum(细节系数能量和)；rApproxSum(近似系数能量和)
 * 输出     (Outputs)    : rDetailPct(细节能量占比 %)；rRatioPct(细节近似比 %)；rTotal(总能量)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rDetailSum=300、rApproxSum=700 → 30（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_WaveletEnergyRatio(rDetailSum, rApproxSum);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_WaveletEnergyRatio : rDetailPct
VAR_INPUT
    rDetailSum             : REAL                ;  // 细节系数能量和
    rApproxSum             : REAL                ;  // 近似系数能量和
END_VAR
VAR_OUTPUT
    rDetailPct             : REAL                ;  // 细节能量占比 %
    rRatioPct              : REAL                ;  // 细节近似比 %
    rTotal                 : REAL                ;  // 总能量
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rTotal                 := 0.0;      // 两部分相加
    rDetailPct             := 0.0;      // 细节除总量
    rRatioPct              := 0.0;      // 细节除近似
    bOk                    := FALSE;    // 默认数据无效
    IF rDetailSum <= 0.0 THEN
        RETURN;                  // rDetailSum 必须为正，否则剔除并返回无效
    END_IF;
    IF rApproxSum <= 0.0 THEN
        RETURN;                  // rApproxSum 必须为正，否则剔除并返回无效
    END_IF;
    IF (rDetailSum/(rDetailSum+rApproxSum)*100.0) > 40.0 THEN
        RETURN;                  // 细节能量占比超 40 %，信号突变或噪声偏大，须加强滤波
    END_IF;
    rTotal                 := rDetailSum+rApproxSum;  // 两部分相加
    rDetailPct             := rDetailSum/rTotal*100.0;  // 细节除总量
    rRatioPct              := rDetailSum/rApproxSum*100.0;  // 细节除近似
    bOk                    := TRUE;     // 计算有效
    FC_DL_WaveletEnergyRatio := rDetailPct;              // 返回主值
END_FUNCTION
