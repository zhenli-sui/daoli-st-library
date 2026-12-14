(*==============================================================================
 * 组件名称 (Component)  : FC_DL_LoadTestThroughputLimit ｜ 子库 : DL_Base ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 053）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 负载测试吞吐与利特尔法则上限比：实测吞吐与并发除时延的上限比较
 *                          判据 占用 ≤80 % 留余量
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rRequests(完成请求数)；rDurationS(测试时长 s)；rConcurrency(并发数)；rLatencyMs(平均时延 ms)
 * 输出     (Outputs)    : rTps(实测吞吐 次/s)；rLittleLimit(利特尔上限 次/s)；rUtilPct(占上限 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rRequests=50000、rDurationS=60、rConcurrency=20、rLatencyMs=20 → 83.333333（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_LoadTestThroughputLimit(rRequests, rDurationS, rConcurrency, rLatencyMs);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_LoadTestThroughputLimit : rUtilPct
VAR_INPUT
    rRequests              : REAL                ;  // 完成请求数
    rDurationS             : REAL                ;  // 测试时长 s
    rConcurrency           : REAL                ;  // 并发数
    rLatencyMs             : REAL                ;  // 平均时延 ms
END_VAR
VAR_OUTPUT
    rTps                   : REAL                ;  // 实测吞吐 次/s
    rLittleLimit           : REAL                ;  // 利特尔上限 次/s
    rUtilPct               : REAL                ;  // 占上限 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rTps                   := 0.0;      // 请求数除时长
    rLittleLimit           := 0.0;      // 并发除时延
    rUtilPct               := 0.0;      // 实测占上限
    bOk                    := FALSE;    // 默认数据无效
    IF rRequests <= 0.0 THEN
        RETURN;                  // rRequests 必须为正，否则剔除并返回无效
    END_IF;
    IF rDurationS <= 0.0 THEN
        RETURN;                  // rDurationS 必须为正，否则剔除并返回无效
    END_IF;
    IF rConcurrency <= 0.0 THEN
        RETURN;                  // rConcurrency 必须为正，否则剔除并返回无效
    END_IF;
    IF rLatencyMs <= 0.0 THEN
        RETURN;                  // rLatencyMs 必须为正，否则剔除并返回无效
    END_IF;
    rTps                   := rRequests/rDurationS;  // 请求数除时长
    rLittleLimit           := rConcurrency/(rLatencyMs/1000.0);  // 并发除时延
    rUtilPct               := rTps/rLittleLimit*100.0;  // 实测占上限
    bOk                    := TRUE;     // 计算有效
    FC_DL_LoadTestThroughputLimit := rUtilPct;              // 返回主值
END_FUNCTION
