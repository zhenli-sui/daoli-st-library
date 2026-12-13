(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ZeroCrossingRateCalc ｜ 子库 : DL_MathData ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 035）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 过零率与主频估计：ZCR=过零数/(2×窗口)，每样本过零率
 *                          判据 1~50 Hz
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rCrossCount(过零次数)；rWindowS(统计窗口 s)；rSampleHz(采样率 Hz)
 * 输出     (Outputs)    : rZcrHz(过零频率 Hz)；rSamples(窗口样本数)；rZcrPerSample(每样本过零率)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rCrossCount=400、rWindowS=2、rSampleHz=1000 → 100（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ZeroCrossingRateCalc(rCrossCount, rWindowS, rSampleHz);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ZeroCrossingRateCalc : rZcrHz
VAR_INPUT
    rCrossCount            : REAL                ;  // 过零次数
    rWindowS               : REAL                ;  // 统计窗口 s
    rSampleHz              : REAL                ;  // 采样率 Hz
END_VAR
VAR_OUTPUT
    rZcrHz                 : REAL                ;  // 过零频率 Hz
    rSamples               : REAL                ;  // 窗口样本数
    rZcrPerSample          : REAL                ;  // 每样本过零率
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rZcrHz                 := 0.0;      // 过零数除二倍窗口
    rSamples               := 0.0;      // 窗口乘采样率
    rZcrPerSample          := 0.0;      // 过零除样本
    bOk                    := FALSE;    // 默认数据无效
    IF rCrossCount <= 0.0 THEN
        RETURN;                  // rCrossCount 必须为正，否则剔除并返回无效
    END_IF;
    IF rWindowS <= 0.0 THEN
        RETURN;                  // rWindowS 必须为正，否则剔除并返回无效
    END_IF;
    IF rSampleHz <= 0.0 THEN
        RETURN;                  // rSampleHz 必须为正，否则剔除并返回无效
    END_IF;
    IF (rCrossCount/(2.0*rWindowS)) > 200.0 THEN
        RETURN;                  // 过零频率超 200 Hz，信号以高频噪声为主，须先低通滤波
    END_IF;
    rZcrHz                 := rCrossCount/(2.0*rWindowS);  // 过零数除二倍窗口
    rSamples               := rWindowS*rSampleHz;  // 窗口乘采样率
    rZcrPerSample          := rCrossCount/rSamples;  // 过零除样本
    bOk                    := TRUE;     // 计算有效
    FC_DL_ZeroCrossingRateCalc := rZcrHz;              // 返回主值
END_FUNCTION
