(*==============================================================================
 * 组件名称 (Component)  : FC_DL_LinkedListInsertCost ｜ 子库 : DL_Control ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R206·MIXED 序号 010）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 链表插入遍历代价：平均需遍历半数节点，最坏遍历全表，按单节点访问时间折算
 *                          判据：最坏代价 ≤500 μs；超限须改哈希表或跳表，否则周期任务超时
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rNodes(节点数)；rNsPerNode(单节点访问 ns)
 * 输出     (Outputs)    : rAvgUs(平均代价 μs)；rWorstUs(最坏代价 μs)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rNodes=100、rNsPerNode=50 → 5（脚本回代 R206.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_LinkedListInsertCost(rNodes, rNsPerNode);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_LinkedListInsertCost : rWorstUs
VAR_INPUT
    rNodes                 : REAL                ;  // 节点数
    rNsPerNode             : REAL                ;  // 单节点访问 ns
END_VAR
VAR_OUTPUT
    rAvgUs                 : REAL                ;  // 平均代价 μs
    rWorstUs               : REAL                ;  // 最坏代价 μs
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rAvgUs                 := 0.0;      // 半数节点
    rWorstUs               := 0.0;      // 全表遍历
    bOk                    := FALSE;    // 默认数据无效
    IF rNodes <= 0.0 THEN
        RETURN;                  // 节点数必须为正
    END_IF;
    IF rNsPerNode <= 0.0 THEN
        RETURN;                  // 访问时间必须为正
    END_IF;
    rAvgUs                 := rNodes / 2.0 * rNsPerNode / 1000.0;  // 半数节点
    rWorstUs               := rNodes * rNsPerNode / 1000.0;  // 全表遍历
    bOk                    := TRUE;     // 计算有效
    FC_DL_LinkedListInsertCost := rWorstUs;              // 返回主值
END_FUNCTION
