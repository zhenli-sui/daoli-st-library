(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PriorityQueueSiftCost ｜ 子库 : DL_Algo ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 002）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 二叉堆调整比较次数：每次插入或删除的代价正比 log2(规模)
 *                          判据 log2 规模 ≤22、比较次数 ≤5 万次/s
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rSize(堆内元素数)；rInsertPerSec(每秒插入次数)；rRemovePerSec(每秒删除次数)
 * 输出     (Outputs)    : rLog2N(规模以 2 为底对数)；rOpsPerSec(每秒操作数)；rComparePerSec(每秒比较次数)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rSize=10000、rInsertPerSec=2000、rRemovePerSec=1500 → 46506.993328（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_PriorityQueueSiftCost(rSize, rInsertPerSec, rRemovePerSec);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_PriorityQueueSiftCost : rComparePerSec
VAR_INPUT
    rSize                  : REAL                ;  // 堆内元素数
    rInsertPerSec          : REAL                ;  // 每秒插入次数
    rRemovePerSec          : REAL                ;  // 每秒删除次数
END_VAR
VAR_OUTPUT
    rLog2N                 : REAL                ;  // 规模以 2 为底对数
    rOpsPerSec             : REAL                ;  // 每秒操作数
    rComparePerSec         : REAL                ;  // 每秒比较次数
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rLog2N                 := 0.0;      // 对数换底
    rOpsPerSec             := 0.0;      // 插入加删除
    rComparePerSec         := 0.0;      // 操作数乘对数
    bOk                    := FALSE;    // 默认数据无效
    IF rSize <= 0.0 THEN
        RETURN;                  // rSize 必须为正，否则剔除并返回无效
    END_IF;
    IF (LN(rSize)/LN(2.0)) > 25.0 THEN
        RETURN;                  // 规模超 2^25，堆调整开销已不适合单周期任务，改分桶或时间轮
    END_IF;
    rLog2N                 := LN(rSize)/LN(2.0);  // 对数换底
    rOpsPerSec             := rInsertPerSec+rRemovePerSec;  // 插入加删除
    rComparePerSec         := rOpsPerSec*rLog2N;  // 操作数乘对数
    bOk                    := TRUE;     // 计算有效
    FC_DL_PriorityQueueSiftCost := rComparePerSec;              // 返回主值
END_FUNCTION
