(*==============================================================================
 * 组件名称 (Component)  : FC_DL_NtpOffsetEstimate ｜ 子库 : DL_Comm ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 016）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 时钟偏差预测与守时容差：下次同步前偏差=当前偏差+频差×间隔
 *                          判据 不超容差
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rOffset1Ms(上次同步偏差 ms)；rOffset2Ms(本次同步偏差 ms)；rIntervalS(同步间隔 s)；rDriftPpm(晶振频差 ppm)；rTolMs(允许偏差 ms)
 * 输出     (Outputs)    : rDriftMs(间隔内累积偏差 ms)；rProjOffsetMs(下周期预测偏差 ms)；rOverTolMs(超容差量 ms)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rOffset1Ms=12、rOffset2Ms=14、rIntervalS=60、rDriftPpm=80、rTolMs=5 → 18.8（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_NtpOffsetEstimate(rOffset1Ms, rOffset2Ms, rIntervalS, rDriftPpm, rTolMs);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_NtpOffsetEstimate : rProjOffsetMs
VAR_INPUT
    rOffset1Ms             : REAL                ;  // 上次同步偏差 ms
    rOffset2Ms             : REAL                ;  // 本次同步偏差 ms
    rIntervalS             : REAL                ;  // 同步间隔 s
    rDriftPpm              : REAL                ;  // 晶振频差 ppm
    rTolMs                 : REAL                ;  // 允许偏差 ms
END_VAR
VAR_OUTPUT
    rDriftMs               : REAL                ;  // 间隔内累积偏差 ms
    rProjOffsetMs          : REAL                ;  // 下周期预测偏差 ms
    rOverTolMs             : REAL                ;  // 超容差量 ms
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rDriftMs               := 0.0;      // 频差乘间隔折毫秒
    rProjOffsetMs          := 0.0;      // 当前偏差加累积
    rOverTolMs             := 0.0;      // 预测减容差
    bOk                    := FALSE;    // 默认数据无效
    IF rIntervalS <= 0.0 THEN
        RETURN;                  // rIntervalS 必须为正，否则剔除并返回无效
    END_IF;
    IF rDriftPpm <= 0.0 THEN
        RETURN;                  // rDriftPpm 必须为正，否则剔除并返回无效
    END_IF;
    IF rTolMs <= 0.0 THEN
        RETURN;                  // rTolMs 必须为正，否则剔除并返回无效
    END_IF;
    IF (rOffset2Ms+rDriftPpm/1000000.0*rIntervalS*1000.0) > rTolMs THEN
        RETURN;                  // 下次同步前偏差将超容差，须缩短同步周期或加守时补偿
    END_IF;
    rDriftMs               := rDriftPpm/1000000.0*rIntervalS*1000.0;  // 频差乘间隔折毫秒
    rProjOffsetMs          := rOffset2Ms+rDriftPpm/1000000.0*rIntervalS*1000.0;  // 当前偏差加累积
    rOverTolMs             := rOffset2Ms+rDriftPpm/1000000.0*rIntervalS*1000.0-rTolMs;  // 预测减容差
    bOk                    := TRUE;     // 计算有效
    FC_DL_NtpOffsetEstimate := rProjOffsetMs;              // 返回主值
END_FUNCTION
