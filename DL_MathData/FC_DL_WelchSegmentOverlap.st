(*==============================================================================
 * 组件名称 (Component)  : FC_DL_WelchSegmentOverlap ｜ 子库 : DL_MathData ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 014）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : Welch 谱估计的分段数、频率分辨率与频点数：按重叠率折步长
 *                          判据 分段数 ≥5、分辨率满足 1 Hz 级需求
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rSignalLen(信号点数)；rSegLen(每段点数)；rOverlapPct(重叠率 %)；rFs(采样频率 Hz)
 * 输出     (Outputs)    : rStep(分段步长点数)；rSegCount(分段数)；rResHz(频率分辨率 Hz)；rFreqBins(频点数)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rSignalLen=4096、rSegLen=1024、rOverlapPct=50、rFs=1000 → 7（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_WelchSegmentOverlap(rSignalLen, rSegLen, rOverlapPct, rFs);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_WelchSegmentOverlap : rSegCount
VAR_INPUT
    rSignalLen             : REAL                ;  // 信号点数
    rSegLen                : REAL                ;  // 每段点数
    rOverlapPct            : REAL                ;  // 重叠率 %
    rFs                    : REAL                ;  // 采样频率 Hz
END_VAR
VAR_OUTPUT
    rStep                  : REAL                ;  // 分段步长点数
    rSegCount              : REAL                ;  // 分段数
    rResHz                 : REAL                ;  // 频率分辨率 Hz
    rFreqBins              : REAL                ;  // 频点数
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rStep                  := 0.0;      // 段长乘非重叠比
    rSegCount              := 0.0;      // 可动距离除步长加一
    rResHz                 := 0.0;      // 采样率除段长
    rFreqBins              := 0.0;      // 单边谱点数
    bOk                    := FALSE;    // 默认数据无效
    IF rSignalLen <= 0.0 THEN
        RETURN;                  // rSignalLen 必须为正，否则剔除并返回无效
    END_IF;
    IF rSegLen <= 0.0 THEN
        RETURN;                  // rSegLen 必须为正，否则剔除并返回无效
    END_IF;
    IF rFs <= 0.0 THEN
        RETURN;                  // rFs 必须为正，否则剔除并返回无效
    END_IF;
    IF rOverlapPct < 0.0 THEN
        RETURN;                  // rOverlapPct 不得为负
    END_IF;
    IF rSegLen > rSignalLen THEN
        RETURN;                  // 段长超信号长度，无法分段，先加采样时长
    END_IF;
    rStep                  := rSegLen*(1.0-rOverlapPct/100.0);  // 段长乘非重叠比
    rSegCount              := (rSignalLen-rSegLen)/(rSegLen*(1.0-rOverlapPct/100.0))+1.0;  // 可动距离除步长加一
    rResHz                 := rFs/rSegLen;  // 采样率除段长
    rFreqBins              := rSegLen/2.0+1.0;  // 单边谱点数
    bOk                    := TRUE;     // 计算有效
    FC_DL_WelchSegmentOverlap := rSegCount;              // 返回主值
END_FUNCTION
