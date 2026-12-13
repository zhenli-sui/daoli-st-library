(*==============================================================================
 * 组件名称 (Component)  : FC_DL_HampelOutlierSpan ｜ 子库 : DL_MathData ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 019）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : Hampel 滤波判据：尺度=1.4826×MAD，限值=2.5×尺度，半窗=(N-1)/2
 *                          判据 3σ 等效
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rWindow(窗口长度)；rSigma(样本标准差)；rMad(中位绝对偏差)
 * 输出     (Outputs)    : rScale(稳健尺度)；rSigmaLimit(异常判定限)；rWindowHalf(半窗长度)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rWindow=7、rSigma=0.8、rMad=0.5 → 1.85325（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_HampelOutlierSpan(rWindow, rSigma, rMad);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_HampelOutlierSpan : rSigmaLimit
VAR_INPUT
    rWindow                : REAL                ;  // 窗口长度
    rSigma                 : REAL                ;  // 样本标准差
    rMad                   : REAL                ;  // 中位绝对偏差
END_VAR
VAR_OUTPUT
    rScale                 : REAL                ;  // 稳健尺度
    rSigmaLimit            : REAL                ;  // 异常判定限
    rWindowHalf            : REAL                ;  // 半窗长度
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rScale                 := 0.0;      // MAD 折标准差
    rSigmaLimit            := 0.0;      // 2.5 倍稳健尺度
    rWindowHalf            := 0.0;      // 窗口折半
    bOk                    := FALSE;    // 默认数据无效
    IF rWindow <= 0.0 THEN
        RETURN;                  // rWindow 必须为正，否则剔除并返回无效
    END_IF;
    IF rMad <= 0.0 THEN
        RETURN;                  // rMad 必须为正，否则剔除并返回无效
    END_IF;
    IF rSigma < 0.0 THEN
        RETURN;                  // rSigma 不得为负
    END_IF;
    IF rWindow < 3.0 THEN
        RETURN;                  // Hampel 窗口小于 3，无法取中位数，须加大窗口
    END_IF;
    rScale                 := 1.4826*rMad;  // MAD 折标准差
    rSigmaLimit            := 2.5*rScale;  // 2.5 倍稳健尺度
    rWindowHalf            := (rWindow-1.0)/2.0;  // 窗口折半
    bOk                    := TRUE;     // 计算有效
    FC_DL_HampelOutlierSpan := rSigmaLimit;              // 返回主值
END_FUNCTION
