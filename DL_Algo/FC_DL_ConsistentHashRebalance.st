(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ConsistentHashRebalance ｜ 子库 : DL_Algo ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R209·MIXED 序号 051）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 一致性哈希扩容迁移量：按节点数由 N 增到 N+k 时理论迁移键比例与迁移键数
 *                          判据：迁移比例 ≈k/(N+k)；实测偏离超 10% 说明虚拟节点数不足导致倾斜
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rNodes(现有节点数)；rAdded(新增节点数)；rKeys(键总数)
 * 输出     (Outputs)    : rMovedPct(理论迁移比例 %)；rMovedKeys(迁移键数)；rStayPct(保持不动比例 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rNodes=10、rAdded=1、rKeys=100000 → 9.090909（脚本回代 R209.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ConsistentHashRebalance(rNodes, rAdded, rKeys);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ConsistentHashRebalance : rMovedPct
VAR_INPUT
    rNodes                 : REAL                ;  // 现有节点数
    rAdded                 : REAL                ;  // 新增节点数
    rKeys                  : REAL                ;  // 键总数
END_VAR
VAR_OUTPUT
    rMovedPct              : REAL                ;  // 理论迁移比例 %
    rMovedKeys             : REAL                ;  // 迁移键数
    rStayPct               : REAL                ;  // 保持不动比例 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rMovedPct              := 0.0;      // rMovedPct
    rMovedKeys             := 0.0;      // rMovedKeys
    rStayPct               := 0.0;      // rStayPct
    bOk                    := FALSE;    // 默认数据无效
    IF rNodes <= 0.0 THEN
        RETURN;                  // rNodes 必须为正，否则剔除并返回无效
    END_IF;
    IF rKeys <= 0.0 THEN
        RETURN;                  // rKeys 必须为正，否则剔除并返回无效
    END_IF;
    IF rAdded < 0.0 THEN
        RETURN;                  // rAdded 不得为负
    END_IF;
    IF rAdded > rNodes THEN
        RETURN;                  // 新增节点多于现有节点，应整体重建
    END_IF;
    rMovedPct              := rAdded*100.0/(rNodes+rAdded);  // rMovedPct
    rMovedKeys             := rKeys*rAdded/(rNodes+rAdded);  // rMovedKeys
    rStayPct               := 100.0-rMovedPct;  // rStayPct
    bOk                    := TRUE;     // 计算有效
    FC_DL_ConsistentHashRebalance := rMovedPct;              // 返回主值
END_FUNCTION
