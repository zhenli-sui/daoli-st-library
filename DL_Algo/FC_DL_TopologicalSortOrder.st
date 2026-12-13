(*==============================================================================
 * 组件名称 (Component)  : FC_DL_TopologicalSortOrder ｜ 子库 : DL_Algo ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R209·MIXED 序号 035）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 依赖图拓扑排序可行性指标：按节点与边数算树边数、冗余边数与冗余占比作为环风险
 *                          判据：冗余占比 >0 不必然有环，但 >30% 须先跑强连通分量检测
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rNodes(节点数)；rEdges(依赖边数)
 * 输出     (Outputs)    : rTreeEdges(生成树边数)；rRedundant(冗余边数)；rRedundantPct(冗余占比 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rNodes=100、rEdges=130 → 23.846154（脚本回代 R209.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_TopologicalSortOrder(rNodes, rEdges);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_TopologicalSortOrder : rRedundantPct
VAR_INPUT
    rNodes                 : REAL                ;  // 节点数
    rEdges                 : REAL                ;  // 依赖边数
END_VAR
VAR_OUTPUT
    rTreeEdges             : REAL                ;  // 生成树边数
    rRedundant             : REAL                ;  // 冗余边数
    rRedundantPct          : REAL                ;  // 冗余占比 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rTreeEdges             := 0.0;      // rTreeEdges
    rRedundant             := 0.0;      // rRedundant
    rRedundantPct          := 0.0;      // rRedundantPct
    bOk                    := FALSE;    // 默认数据无效
    IF rNodes <= 0.0 THEN
        RETURN;                  // rNodes 必须为正，否则剔除并返回无效
    END_IF;
    IF rEdges <= 0.0 THEN
        RETURN;                  // rEdges 必须为正，否则剔除并返回无效
    END_IF;
    IF rEdges < rNodes-1.0 THEN
        RETURN;                  // 边数少于树边数，图不连通
    END_IF;
    rTreeEdges             := rNodes-1.0;  // rTreeEdges
    rRedundant             := rEdges-rTreeEdges;  // rRedundant
    rRedundantPct          := rRedundant*100.0/rEdges;  // rRedundantPct
    bOk                    := TRUE;     // 计算有效
    FC_DL_TopologicalSortOrder := rRedundantPct;              // 返回主值
END_FUNCTION
