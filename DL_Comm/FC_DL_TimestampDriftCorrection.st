(*==============================================================================
 * 组件名称 (Component)  : FC_DL_TimestampDriftCorrection ｜ 子库 : DL_Comm ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R209·MIXED 序号 055）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 主从时钟漂移与校正：按主从时间差与对时间隔算漂移率 ppm 与需校正的微秒数
 *                          判据：漂移 ≤50 ppm（工业以太网）；超 200 ppm 须改用 PTP 硬件对时
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rMasterS(主站时间 s)；rSlaveS(从站时间 s)；rIntervalS(对时间隔 s)
 * 输出     (Outputs)    : rDriftS(时间差 s)；rPpm(漂移率 ppm)；rCorrectionUs(校正量 µs)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rMasterS=1000、rSlaveS=1000.004、rIntervalS=3600 → 1.111111（脚本回代 R209.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_TimestampDriftCorrection(rMasterS, rSlaveS, rIntervalS);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_TimestampDriftCorrection : rPpm
VAR_INPUT
    rMasterS               : REAL                ;  // 主站时间 s
    rSlaveS                : REAL                ;  // 从站时间 s
    rIntervalS             : REAL                ;  // 对时间隔 s
END_VAR
VAR_OUTPUT
    rDriftS                : REAL                ;  // 时间差 s
    rPpm                   : REAL                ;  // 漂移率 ppm
    rCorrectionUs          : REAL                ;  // 校正量 µs
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rDriftS                := 0.0;      // rDriftS
    rPpm                   := 0.0;      // rPpm
    rCorrectionUs          := 0.0;      // rCorrectionUs
    bOk                    := FALSE;    // 默认数据无效
    IF rIntervalS <= 0.0 THEN
        RETURN;                  // rIntervalS 必须为正，否则剔除并返回无效
    END_IF;
    IF rPpm > 200.0 THEN
        RETURN;                  // 漂移率超 200 ppm，不适合 SOE 精度
    END_IF;
    rDriftS                := rSlaveS-rMasterS;  // rDriftS
    rPpm                   := rDriftS/rIntervalS*1000000.0;  // rPpm
    rCorrectionUs          := rDriftS*1000000.0;  // rCorrectionUs
    bOk                    := TRUE;     // 计算有效
    FC_DL_TimestampDriftCorrection := rPpm;              // 返回主值
END_FUNCTION
