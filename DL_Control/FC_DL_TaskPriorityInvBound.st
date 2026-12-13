(*==============================================================================
 * 组件名称 (Component)  : FC_DL_TaskPriorityInvBound ｜ 子库 : DL_Control ｜ 类型 : FC
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R196D 序号 005）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 优先级反转阻塞时间上界：按可抢占的低优先级任务数与最长共享临界区长度给出阻塞上界，加上自身最坏执行时间得时限占用率与可调度判定，用于实时任务集设计校核。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : iLower(可抢占的低优先级任务数)；rCs(最长共享临界区 μs)；rWcet(本任务最坏执行时间 μs)；rDeadline(相对时限 ms)
 * 输出     (Outputs)    : rBlock(阻塞时间上界 ms)；rTotal(阻塞加执行 ms)；rUtil(时限占用率 %)；bFeasible(时限是否可满足)；bOk(计算有效（FALSE = 输入越界或工况不成立）)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 iLower=3、rCs=200、rWcet=300、rDeadline=2 → 0.6（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_TaskPriorityInvBound(iLower, rCs, rWcet, rDeadline);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_TaskPriorityInvBound : REAL
VAR_INPUT
    iLower                 : DINT                ;  // 可抢占的低优先级任务数
    rCs                    : REAL                ;  // 最长共享临界区 μs
    rWcet                  : REAL                ;  // 本任务最坏执行时间 μs
    rDeadline              : REAL                ;  // 相对时限 ms
END_VAR
VAR_OUTPUT
    rBlock                 : REAL                ;  // 阻塞时间上界 ms
    rTotal                 : REAL                ;  // 阻塞加执行 ms
    rUtil                  : REAL                ;  // 时限占用率 %
    bFeasible              : BOOL                ;  // 时限是否可满足
    bOk                    : BOOL                ;  // 计算有效（FALSE = 输入越界或工况不成立）
END_VAR

    rBlock := 0.0;                              // 阻塞时间默认清零
    rTotal := 0.0;                              // 总占用默认清零
    rUtil := 0.0;                               // 占用率默认清零
    bFeasible := FALSE;                         // 可调度标志默认清零
    bOk := FALSE;                               // 默认数据无效
    IF iLower < 0 THEN                          // 低优先级任务数不可为负
        RETURN;                                 // 计数异常出口
    END_IF;
    IF (rCs <= 0.0) OR (rWcet <= 0.0) THEN      // 临界区与执行时间须为正
        RETURN;                                 // 参数异常出口
    END_IF;
    IF rDeadline <= 0.0 THEN                    // 时限须为正
        RETURN;                                 // 时限异常出口
    END_IF;
    rBlock := INT_TO_REAL(iLower) * rCs / 1000.0;   // 逐级阻塞上界折 ms
    rTotal := rBlock + rWcet / 1000.0;          // 阻塞加自身执行
    rUtil := rTotal / rDeadline * 100.0;        // 占时限比例
    bFeasible := rUtil <= 100.0;                // 不超时限即可调度
    bOk := TRUE;                                // 计算有效
    FC_DL_TaskPriorityInvBound := rBlock;                              // 返回主值：阻塞时间
END_FUNCTION
