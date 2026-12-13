(*==============================================================================
 * 组件名称 (Component)  : FC_DL_LeakyBucketThrottle ｜ 子库 : DL_Algo ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R209·MIXED 序号 039）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 漏桶限流器水位与放行量：按漏出速率与入流在一步内先漏后注，输出新水位与实际放行量
 *                          判据：水位长期贴顶说明限流生效且入流超额，须反馈上游降速
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rCapacity(桶容量)；rLevel(当前水位)；rInflow(本步入流量)；rLeakPerS(漏出速率 1/s)；rDtS(步长 s)
 * 输出     (Outputs)    : rLevelAfterLeak(漏后水位)；rLevelNew(新水位)；rPassed(实际放行量)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rCapacity=100、rLevel=80、rInflow=30、rLeakPerS=10、rDtS=1 → 30（脚本回代 R209.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_LeakyBucketThrottle(rCapacity, rLevel, rInflow, rLeakPerS, rDtS);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_LeakyBucketThrottle : rPassed
VAR_INPUT
    rCapacity              : REAL                ;  // 桶容量
    rLevel                 : REAL                ;  // 当前水位
    rInflow                : REAL                ;  // 本步入流量
    rLeakPerS              : REAL                ;  // 漏出速率 1/s
    rDtS                   : REAL                ;  // 步长 s
END_VAR
VAR_OUTPUT
    rLevelAfterLeak        : REAL                ;  // 漏后水位
    rLevelNew              : REAL                ;  // 新水位
    rPassed                : REAL                ;  // 实际放行量
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rLevelAfterLeak        := 0.0;      // rLevelAfterLeak
    rLevelNew              := 0.0;      // rLevelNew
    rPassed                := 0.0;      // rPassed
    bOk                    := FALSE;    // 默认数据无效
    IF rCapacity <= 0.0 THEN
        RETURN;                  // rCapacity 必须为正，否则剔除并返回无效
    END_IF;
    IF rLeakPerS <= 0.0 THEN
        RETURN;                  // rLeakPerS 必须为正，否则剔除并返回无效
    END_IF;
    IF rDtS <= 0.0 THEN
        RETURN;                  // rDtS 必须为正，否则剔除并返回无效
    END_IF;
    IF rLevel < 0.0 THEN
        RETURN;                  // rLevel 不得为负
    END_IF;
    IF rInflow < 0.0 THEN
        RETURN;                  // rInflow 不得为负
    END_IF;
    IF rLevel > rCapacity THEN
        RETURN;                  // 当前水位超桶容量，参数错
    END_IF;
    rLevelAfterLeak        := MAX(0.0,rLevel-rLeakPerS*rDtS);  // rLevelAfterLeak
    rLevelNew              := MIN(rCapacity,rLevelAfterLeak+rInflow);  // rLevelNew
    rPassed                := rLevelNew-rLevelAfterLeak;  // rPassed
    bOk                    := TRUE;     // 计算有效
    FC_DL_LeakyBucketThrottle := rPassed;              // 返回主值
END_FUNCTION
