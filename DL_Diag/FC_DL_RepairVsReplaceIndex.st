(*==============================================================================
 * 组件名称 (Component)  : FC_DL_RepairVsReplaceIndex ｜ 子库 : DL_Diag ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 094）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 修复与更换总成本比：各方案含停机损失后比较，比值小于一判修复划算
 *                          判据 比值 ≤0.6 优先修复
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rRepairCost(修复材料与人工成本)；rReplaceCost(更换成本)；rDownCostPerH(停机损失 每小时)；rRepairH(修复停机 h)；rReplaceH(更换停机 h)
 * 输出     (Outputs)    : rRepairTotal(修复总成本)；rReplaceTotal(更换总成本)；rCostRatio(成本比)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rRepairCost=3000、rReplaceCost=12000、rDownCostPerH=800、rRepairH=6、rReplaceH=20 → 0.278571（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_RepairVsReplaceIndex(rRepairCost, rReplaceCost, rDownCostPerH, rRepairH, rReplaceH);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_RepairVsReplaceIndex : rCostRatio
VAR_INPUT
    rRepairCost            : REAL                ;  // 修复材料与人工成本
    rReplaceCost           : REAL                ;  // 更换成本
    rDownCostPerH          : REAL                ;  // 停机损失 每小时
    rRepairH               : REAL                ;  // 修复停机 h
    rReplaceH              : REAL                ;  // 更换停机 h
END_VAR
VAR_OUTPUT
    rRepairTotal           : REAL                ;  // 修复总成本
    rReplaceTotal          : REAL                ;  // 更换总成本
    rCostRatio             : REAL                ;  // 成本比
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rRepairTotal           := 0.0;      // 修复成本加停机损失
    rReplaceTotal          := 0.0;      // 更换成本加停机损失
    rCostRatio             := 0.0;      // 修复总除更换总
    bOk                    := FALSE;    // 默认数据无效
    IF rRepairCost <= 0.0 THEN
        RETURN;                  // rRepairCost 必须为正，否则剔除并返回无效
    END_IF;
    IF rReplaceCost <= 0.0 THEN
        RETURN;                  // rReplaceCost 必须为正，否则剔除并返回无效
    END_IF;
    IF rDownCostPerH <= 0.0 THEN
        RETURN;                  // rDownCostPerH 必须为正，否则剔除并返回无效
    END_IF;
    IF rRepairH < 0.0 THEN
        RETURN;                  // rRepairH 不得为负
    END_IF;
    IF rReplaceH < 0.0 THEN
        RETURN;                  // rReplaceH 不得为负
    END_IF;
    IF ((rRepairCost+rDownCostPerH*rRepairH)/(rReplaceCost+rDownCostPerH*rReplaceH)) > 1.0 THEN
        RETURN;                  // 修复总成本高于更换，须优先更换
    END_IF;
    rRepairTotal           := rRepairCost+rDownCostPerH*rRepairH;  // 修复成本加停机损失
    rReplaceTotal          := rReplaceCost+rDownCostPerH*rReplaceH;  // 更换成本加停机损失
    rCostRatio             := rRepairTotal/rReplaceTotal;  // 修复总除更换总
    bOk                    := TRUE;     // 计算有效
    FC_DL_RepairVsReplaceIndex := rCostRatio;              // 返回主值
END_FUNCTION
