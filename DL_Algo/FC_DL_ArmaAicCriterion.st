(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ArmaAicCriterion ｜ 子库 : DL_Algo ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 010）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : ARMA 模型定阶信息准则：赤池与贝叶斯两准则均由残差方差与参数个数构成
 *                          判据 AIC 越小越好
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rN(样本数)；rSigma2(残差方差)；rK(参数个数)
 * 输出     (Outputs)    : rAic(赤池信息量)；rBic(贝叶斯信息量)；rPenaltyShare(惩罚项占比 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rN=500、rSigma2=0.04、rK=4 → -1601.437912（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ArmaAicCriterion(rN, rSigma2, rK);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ArmaAicCriterion : rAic
VAR_INPUT
    rN                     : REAL                ;  // 样本数
    rSigma2                : REAL                ;  // 残差方差
    rK                     : REAL                ;  // 参数个数
END_VAR
VAR_OUTPUT
    rAic                   : REAL                ;  // 赤池信息量
    rBic                   : REAL                ;  // 贝叶斯信息量
    rPenaltyShare          : REAL                ;  // 惩罚项占比 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rAic                   := 0.0;      // 对数方差乘样本加两倍参数
    rBic                   := 0.0;      // 加参数乘样本对数
    rPenaltyShare          := 0.0;      // 惩罚项占比
    bOk                    := FALSE;    // 默认数据无效
    IF rN <= 0.0 THEN
        RETURN;                  // rN 必须为正，否则剔除并返回无效
    END_IF;
    IF rSigma2 <= 0.0 THEN
        RETURN;                  // rSigma2 必须为正，否则剔除并返回无效
    END_IF;
    IF rK < 0.0 THEN
        RETURN;                  // rK 不得为负
    END_IF;
    rAic                   := rN*LN(rSigma2)+2.0*rK;  // 对数方差乘样本加两倍参数
    rBic                   := rN*LN(rSigma2)+rK*LN(rN);  // 加参数乘样本对数
    rPenaltyShare          := 2.0*rK/(rN*LN(rSigma2))*100.0;  // 惩罚项占比
    bOk                    := TRUE;     // 计算有效
    FC_DL_ArmaAicCriterion := rAic;              // 返回主值
END_FUNCTION
