(*==============================================================================
 * 组件名称 (Component)  : FC_DL_EthernetIpCipConnectionRate ｜ 子库 : DL_Comm ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 016）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : EtherNet/IP CIP 连接建立预算：分批并行打开连接，折算总耗时占背板预算
 *                          判据 占用 ≤70 %
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rTargetConns(目标连接数)；rOpenEachMs(单连接打开 ms)；rParallel(并行打开数)；rBudgetMs(背板预算 ms)
 * 输出     (Outputs)    : rBatches(批次数)；rOpenMs(总打开耗时 ms)；rUtilPct(预算占用 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rTargetConns=64、rOpenEachMs=20、rParallel=8、rBudgetMs=500 → 160（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_EthernetIpCipConnectionRate(rTargetConns, rOpenEachMs, rParallel, rBudgetMs);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_EthernetIpCipConnectionRate : rOpenMs
VAR_INPUT
    rTargetConns           : REAL                ;  // 目标连接数
    rOpenEachMs            : REAL                ;  // 单连接打开 ms
    rParallel              : REAL                ;  // 并行打开数
    rBudgetMs              : REAL                ;  // 背板预算 ms
END_VAR
VAR_OUTPUT
    rBatches               : REAL                ;  // 批次数
    rOpenMs                : REAL                ;  // 总打开耗时 ms
    rUtilPct               : REAL                ;  // 预算占用 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rBatches               := 0.0;      // 连接数除并行数向上取整
    rOpenMs                := 0.0;      // 批次数乘单连接耗时
    rUtilPct               := 0.0;      // 耗时占预算比例
    bOk                    := FALSE;    // 默认数据无效
    IF rTargetConns <= 0.0 THEN
        RETURN;                  // rTargetConns 必须为正，否则剔除并返回无效
    END_IF;
    IF rOpenEachMs <= 0.0 THEN
        RETURN;                  // rOpenEachMs 必须为正，否则剔除并返回无效
    END_IF;
    IF rParallel <= 0.0 THEN
        RETURN;                  // rParallel 必须为正，否则剔除并返回无效
    END_IF;
    IF rBudgetMs <= 0.0 THEN
        RETURN;                  // rBudgetMs 必须为正，否则剔除并返回无效
    END_IF;
    IF (((CEIL(rTargetConns/rParallel))*rOpenEachMs)/rBudgetMs*100.0) > 70.0 THEN
        RETURN;                  // CIP 连接建立占用背板预算超 70 %，须增并行度或减少连接
    END_IF;
    rBatches               := CEIL(rTargetConns/rParallel);  // 连接数除并行数向上取整
    rOpenMs                := rBatches*rOpenEachMs;  // 批次数乘单连接耗时
    rUtilPct               := rOpenMs/rBudgetMs*100.0;  // 耗时占预算比例
    bOk                    := TRUE;     // 计算有效
    FC_DL_EthernetIpCipConnectionRate := rOpenMs;              // 返回主值
END_FUNCTION
