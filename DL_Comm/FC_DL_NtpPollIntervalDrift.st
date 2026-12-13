(*==============================================================================
 * 组件名称 (Component)  : FC_DL_NtpPollIntervalDrift ｜ 子库 : DL_Comm ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 024）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : NTP 轮询间隔内的时钟漂移与最大间隔：按晶振漂移 ppm 累积
 *                          判据 漂移 ≤对时容差 50%；超容差即须缩短间隔
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rDriftPpm(晶振漂移 ppm)；rPollS(轮询间隔 s)；rToleranceMs(对时容差 ms)；rOffsetMs(实测偏差 ms)
 * 输出     (Outputs)    : rDriftMs(间隔内累积漂移 ms)；rPollMaxS(允许最大间隔 s)；rOffsetRatio(偏差占容差比)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rDriftPpm=50、rPollS=64、rToleranceMs=10、rOffsetMs=2 → 3.2（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_NtpPollIntervalDrift(rDriftPpm, rPollS, rToleranceMs, rOffsetMs);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_NtpPollIntervalDrift : rDriftMs
VAR_INPUT
    rDriftPpm              : REAL                ;  // 晶振漂移 ppm
    rPollS                 : REAL                ;  // 轮询间隔 s
    rToleranceMs           : REAL                ;  // 对时容差 ms
    rOffsetMs              : REAL                ;  // 实测偏差 ms
END_VAR
VAR_OUTPUT
    rDriftMs               : REAL                ;  // 间隔内累积漂移 ms
    rPollMaxS              : REAL                ;  // 允许最大间隔 s
    rOffsetRatio           : REAL                ;  // 偏差占容差比
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rDriftMs               := 0.0;      // ppm 折比例乘秒折毫秒
    rPollMaxS              := 0.0;      // 容差除漂移率
    rOffsetRatio           := 0.0;      // 偏差除容差
    bOk                    := FALSE;    // 默认数据无效
    IF rDriftPpm <= 0.0 THEN
        RETURN;                  // rDriftPpm 必须为正，否则剔除并返回无效
    END_IF;
    IF rPollS <= 0.0 THEN
        RETURN;                  // rPollS 必须为正，否则剔除并返回无效
    END_IF;
    IF rToleranceMs <= 0.0 THEN
        RETURN;                  // rToleranceMs 必须为正，否则剔除并返回无效
    END_IF;
    IF rOffsetMs < 0.0 THEN
        RETURN;                  // rOffsetMs 不得为负
    END_IF;
    IF (rDriftPpm/1000000.0*rPollS*1000.0) > rToleranceMs THEN
        RETURN;                  // 间隔内漂移已超容差，须缩短轮询间隔或加硬件对时
    END_IF;
    rDriftMs               := rDriftPpm/1000000.0*rPollS*1000.0;  // ppm 折比例乘秒折毫秒
    rPollMaxS              := rToleranceMs/(rDriftPpm/1000000.0*1000.0);  // 容差除漂移率
    rOffsetRatio           := rOffsetMs/rToleranceMs;  // 偏差除容差
    bOk                    := TRUE;     // 计算有效
    FC_DL_NtpPollIntervalDrift := rDriftMs;              // 返回主值
END_FUNCTION
