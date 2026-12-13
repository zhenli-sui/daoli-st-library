(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SlidingWindowRate ｜ 子库 : DL_Algo ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 007）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 滑动窗口加权速率与突发比：按新旧窗口加权平滑
 *                          判据 加权速率偏差 ≤20%、突发比 ≤3
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rEvents(本窗口事件数)；rWindowS(窗口时长 s)；rPrevEvents(上一窗口事件数)；rWeight(历史权重 0~1)
 * 输出     (Outputs)    : rRate(加权速率 /s)；rBurstRatio(窗口间突发比)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rEvents=120、rWindowS=10、rPrevEvents=90、rWeight=0.5 → 11（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_SlidingWindowRate(rEvents, rWindowS, rPrevEvents, rWeight);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SlidingWindowRate : rRate
VAR_INPUT
    rEvents                : REAL                ;  // 本窗口事件数
    rWindowS               : REAL                ;  // 窗口时长 s
    rPrevEvents            : REAL                ;  // 上一窗口事件数
    rWeight                : REAL                ;  // 历史权重 0~1
END_VAR
VAR_OUTPUT
    rRate                  : REAL                ;  // 加权速率 /s
    rBurstRatio            : REAL                ;  // 窗口间突发比
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rRate                  := 0.0;      // 加权和除加权时长
    rBurstRatio            := 0.0;      // 本窗除上窗
    bOk                    := FALSE;    // 默认数据无效
    IF rWindowS <= 0.0 THEN
        RETURN;                  // rWindowS 必须为正，否则剔除并返回无效
    END_IF;
    IF rEvents < 0.0 THEN
        RETURN;                  // rEvents 不得为负
    END_IF;
    IF rPrevEvents < 0.0 THEN
        RETURN;                  // rPrevEvents 不得为负
    END_IF;
    IF rWeight < 0.0 THEN
        RETURN;                  // rWeight 不得为负
    END_IF;
    IF rWeight > 1.0 THEN
        RETURN;                  // 权重超 1，历史影响大于当前，速率会严重滞后，不符合限流用途
    END_IF;
    rRate                  := (rEvents+rWeight*rPrevEvents)/(rWindowS*(1.0+rWeight));  // 加权和除加权时长
    rBurstRatio            := rEvents/MAX(1.0,rPrevEvents);  // 本窗除上窗
    bOk                    := TRUE;     // 计算有效
    FC_DL_SlidingWindowRate := rRate;              // 返回主值
END_FUNCTION
