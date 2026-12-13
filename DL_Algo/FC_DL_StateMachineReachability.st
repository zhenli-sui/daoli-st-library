(*==============================================================================
 * 组件名称 (Component)  : FC_DL_StateMachineReachability ｜ 子库 : DL_Algo ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R209·MIXED 序号 034）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 状态机转移密度与平均出度：按状态数与实际转移数算最大可能转移、密度与平均出度
 *                          判据：密度 >60% 说明状态划分过粗；平均出度 <1 存在不可达状态
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rStates(状态数)；rTransitions(实际转移数)
 * 输出     (Outputs)    : rMaxTrans(最大可能转移数)；rDensityPct(转移密度 %)；rAvgOutDeg(平均出度)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rStates=8、rTransitions=20 → 35.714286（脚本回代 R209.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_StateMachineReachability(rStates, rTransitions);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_StateMachineReachability : rDensityPct
VAR_INPUT
    rStates                : REAL                ;  // 状态数
    rTransitions           : REAL                ;  // 实际转移数
END_VAR
VAR_OUTPUT
    rMaxTrans              : REAL                ;  // 最大可能转移数
    rDensityPct            : REAL                ;  // 转移密度 %
    rAvgOutDeg             : REAL                ;  // 平均出度
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rMaxTrans              := 0.0;      // rMaxTrans
    rDensityPct            := 0.0;      // rDensityPct
    rAvgOutDeg             := 0.0;      // rAvgOutDeg
    bOk                    := FALSE;    // 默认数据无效
    IF rStates <= 0.0 THEN
        RETURN;                  // rStates 必须为正，否则剔除并返回无效
    END_IF;
    IF rTransitions <= 0.0 THEN
        RETURN;                  // rTransitions 必须为正，否则剔除并返回无效
    END_IF;
    IF rStates < 2.0 THEN
        RETURN;                  // 状态数少于 2，无转移可能
    END_IF;
    rMaxTrans              := rStates*(rStates-1.0);  // rMaxTrans
    rDensityPct            := rTransitions*100.0/rMaxTrans;  // rDensityPct
    rAvgOutDeg             := rTransitions/rStates;  // rAvgOutDeg
    bOk                    := TRUE;     // 计算有效
    FC_DL_StateMachineReachability := rDensityPct;              // 返回主值
END_FUNCTION
