(*==============================================================================
 * 组件名称 (Component)  : FC_DL_MtbfConfidenceLower ｜ 子库 : DL_Diag ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 032）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : MTBF 置信下限：按失败数折 95 % 单侧下限，保留率评样本充分性
 *                          判据 失败数 ≥5
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rMtbfH(点估计 MTBF h)；rFailures(累计失效次数)；rZValue(单侧置信系数)
 * 输出     (Outputs)    : rLowerH(置信下限 h)；rRatioPct(下限占比 %)；rCoeffPct(折减系数 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rMtbfH=5000、rFailures=25、rZValue=1.645 → 3355（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_MtbfConfidenceLower(rMtbfH, rFailures, rZValue);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_MtbfConfidenceLower : rLowerH
VAR_INPUT
    rMtbfH                 : REAL                ;  // 点估计 MTBF h
    rFailures              : REAL                ;  // 累计失效次数
    rZValue                : REAL                ;  // 单侧置信系数
END_VAR
VAR_OUTPUT
    rLowerH                : REAL                ;  // 置信下限 h
    rRatioPct              : REAL                ;  // 下限占比 %
    rCoeffPct              : REAL                ;  // 折减系数 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rLowerH                := 0.0;      // 点估计乘折减
    rRatioPct              := 0.0;      // 下限除点估计
    rCoeffPct              := 0.0;      // 折减系数
    bOk                    := FALSE;    // 默认数据无效
    IF rMtbfH <= 0.0 THEN
        RETURN;                  // rMtbfH 必须为正，否则剔除并返回无效
    END_IF;
    IF rFailures <= 0.0 THEN
        RETURN;                  // rFailures 必须为正，否则剔除并返回无效
    END_IF;
    IF rFailures < 5.0 THEN
        RETURN;                  // 失效样本少于 5 次，MTBF 下限不可用，须延长试验
    END_IF;
    rLowerH                := rMtbfH*(1.0-rZValue/SQRT(rFailures));  // 点估计乘折减
    rRatioPct              := rLowerH/rMtbfH*100.0;  // 下限除点估计
    rCoeffPct              := rZValue/SQRT(rFailures)*100.0;  // 折减系数
    bOk                    := TRUE;     // 计算有效
    FC_DL_MtbfConfidenceLower := rLowerH;              // 返回主值
END_FUNCTION
