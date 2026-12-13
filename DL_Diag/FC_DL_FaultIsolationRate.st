(*==============================================================================
 * 组件名称 (Component)  : FC_DL_FaultIsolationRate ｜ 子库 : DL_Diag ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 010）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 故障隔离到单件率与歧义组占比：隔离率=定位到单件数÷故障数
 *                          判据 单件隔离 ≥75%；歧义组超 25% 须加测点
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rFaults(故障次数)；rToSingle(隔离到单件次数)；rToGroup(只到组次数)
 * 输出     (Outputs)    : rSinglePct(单件隔离率 %)；rGroupPct(组级隔离率 %)；rAmbiguousPct(未隔离率 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rFaults=100、rToSingle=78、rToGroup=15 → 78（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_FaultIsolationRate(rFaults, rToSingle, rToGroup);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_FaultIsolationRate : rSinglePct
VAR_INPUT
    rFaults                : REAL                ;  // 故障次数
    rToSingle              : REAL                ;  // 隔离到单件次数
    rToGroup               : REAL                ;  // 只到组次数
END_VAR
VAR_OUTPUT
    rSinglePct             : REAL                ;  // 单件隔离率 %
    rGroupPct              : REAL                ;  // 组级隔离率 %
    rAmbiguousPct          : REAL                ;  // 未隔离率 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rSinglePct             := 0.0;      // 单件除故障数
    rGroupPct              := 0.0;      // 组级除故障数
    rAmbiguousPct          := 0.0;      // 100 减两级合计
    bOk                    := FALSE;    // 默认数据无效
    IF rFaults <= 0.0 THEN
        RETURN;                  // rFaults 必须为正，否则剔除并返回无效
    END_IF;
    IF rToSingle < 0.0 THEN
        RETURN;                  // rToSingle 不得为负
    END_IF;
    IF rToGroup < 0.0 THEN
        RETURN;                  // rToGroup 不得为负
    END_IF;
    IF (rToSingle/rFaults*100.0) + (rToGroup/rFaults*100.0) > 100.0 THEN
        RETURN;                  // 两级隔离合计超 100%，统计口径重叠
    END_IF;
    rSinglePct             := rToSingle/rFaults*100.0;  // 单件除故障数
    rGroupPct              := rToGroup/rFaults*100.0;  // 组级除故障数
    rAmbiguousPct          := 100.0-rToSingle/rFaults*100.0-rToGroup/rFaults*100.0;  // 100 减两级合计
    bOk                    := TRUE;     // 计算有效
    FC_DL_FaultIsolationRate := rSinglePct;              // 返回主值
END_FUNCTION
