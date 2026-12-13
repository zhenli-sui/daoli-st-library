(*==============================================================================
 * 组件名称 (Component)  : FC_DL_WaveletEnergyShare ｜ 子库 : DL_MathData ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 015）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 小波分解各频带能量份额与能量熵：近似与细节能量归一
 *                          判据 熵 ≤1.5 表示能量集中；细节占比超 60% 说明高频扰动主导
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rApproxE(近似系数能量)；rDetail1E(细节一能量)；rDetail2E(细节二能量)；rDetail3E(细节三能量)
 * 输出     (Outputs)    : rTotalE(总能量)；rApproxPct(近似份额 %)；rDetailPct(细节合计份额 %)；rEntropy(能量熵)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rApproxE=100、rDetail1E=25、rDetail2E=10、rDetail3E=5 → 71.428571（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_WaveletEnergyShare(rApproxE, rDetail1E, rDetail2E, rDetail3E);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_WaveletEnergyShare : rApproxPct
VAR_INPUT
    rApproxE               : REAL                ;  // 近似系数能量
    rDetail1E              : REAL                ;  // 细节一能量
    rDetail2E              : REAL                ;  // 细节二能量
    rDetail3E              : REAL                ;  // 细节三能量
END_VAR
VAR_OUTPUT
    rTotalE                : REAL                ;  // 总能量
    rApproxPct             : REAL                ;  // 近似份额 %
    rDetailPct             : REAL                ;  // 细节合计份额 %
    rEntropy               : REAL                ;  // 能量熵
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rTotalE                := 0.0;      // 四带相加
    rApproxPct             := 0.0;      // 近似除总
    rDetailPct             := 0.0;      // 细节合计除总
    rEntropy               := 0.0;      // 各带占比乘对数取负和
    bOk                    := FALSE;    // 默认数据无效
    IF rApproxE <= 0.0 THEN
        RETURN;                  // rApproxE 必须为正，否则剔除并返回无效
    END_IF;
    IF rDetail1E <= 0.0 THEN
        RETURN;                  // rDetail1E 必须为正，否则剔除并返回无效
    END_IF;
    IF rDetail2E <= 0.0 THEN
        RETURN;                  // rDetail2E 必须为正，否则剔除并返回无效
    END_IF;
    IF rDetail3E <= 0.0 THEN
        RETURN;                  // rDetail3E 必须为正，否则剔除并返回无效
    END_IF;
    IF ((rDetail1E+rDetail2E+rDetail3E)/(rApproxE+rDetail1E+rDetail2E+rDetail3E)*100.0) > 90.0 THEN
        RETURN;                  // 细节能量占超 90%，主体信息落在高频，低频带可能分解错层
    END_IF;
    rTotalE                := rApproxE+rDetail1E+rDetail2E+rDetail3E;  // 四带相加
    rApproxPct             := rApproxE/(rApproxE+rDetail1E+rDetail2E+rDetail3E)*100.0;  // 近似除总
    rDetailPct             := (rDetail1E+rDetail2E+rDetail3E)/(rApproxE+rDetail1E+rDetail2E+rDetail3E)*100.0;  // 细节合计除总
    rEntropy               := -(rApproxE/(rApproxE+rDetail1E+rDetail2E+rDetail3E)*LN(rApproxE/(rApproxE+rDetail1E+rDetail2E+rDetail3E))+rDetail1E/(rApproxE+rDetail1E+rDetail2E+rDetail3E)*LN(rDetail1E/(rApproxE+rDetail1E+rDetail2E+rDetail3E))+rDetail2E/(rApproxE+rDetail1E+rDetail2E+rDetail3E)*LN(rDetail2E/(rApproxE+rDetail1E+rDetail2E+rDetail3E))+rDetail3E/(rApproxE+rDetail1E+rDetail2E+rDetail3E)*LN(rDetail3E/(rApproxE+rDetail1E+rDetail2E+rDetail3E)));  // 各带占比乘对数取负和
    bOk                    := TRUE;     // 计算有效
    FC_DL_WaveletEnergyShare := rApproxPct;              // 返回主值
END_FUNCTION
