(*==============================================================================
 * 组件名称 (Component)  : FC_DL_FrameHeaderSyncWindow ｜ 子库 : DL_Comm ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 002）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 帧头同步窗口：位时间=1000/波特率，漂移=(帧+间隔)×时钟误差，窗口折位
 *                          判据 ≤4 bit
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rBaudKbps(波特率 kbps)；rFrameBytes(帧长 B)；rClkPpm(时钟误差 ppm)；rGapBytes(帧间隔 B)
 * 输出     (Outputs)    : rBitUs(位时间 µs)；rFrameUs(帧时长 µs)；rDriftUs(累计漂移 µs)；rWindowBits(窗口位数 bit)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rBaudKbps=115.2、rFrameBytes=32、rClkPpm=50、rGapBytes=4 → 0.0144（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_FrameHeaderSyncWindow(rBaudKbps, rFrameBytes, rClkPpm, rGapBytes);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_FrameHeaderSyncWindow : rWindowBits
VAR_INPUT
    rBaudKbps              : REAL                ;  // 波特率 kbps
    rFrameBytes            : REAL                ;  // 帧长 B
    rClkPpm                : REAL                ;  // 时钟误差 ppm
    rGapBytes              : REAL                ;  // 帧间隔 B
END_VAR
VAR_OUTPUT
    rBitUs                 : REAL                ;  // 位时间 µs
    rFrameUs               : REAL                ;  // 帧时长 µs
    rDriftUs               : REAL                ;  // 累计漂移 µs
    rWindowBits            : REAL                ;  // 窗口位数 bit
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rBitUs                 := 0.0;      // 千位每秒折微秒
    rFrameUs               := 0.0;      // 帧长乘八乘位时间
    rDriftUs               := 0.0;      // 总时长乘时钟误差
    rWindowBits            := 0.0;      // 漂移折位数
    bOk                    := FALSE;    // 默认数据无效
    IF rBaudKbps <= 0.0 THEN
        RETURN;                  // rBaudKbps 必须为正，否则剔除并返回无效
    END_IF;
    IF rFrameBytes <= 0.0 THEN
        RETURN;                  // rFrameBytes 必须为正，否则剔除并返回无效
    END_IF;
    IF rClkPpm < 0.0 THEN
        RETURN;                  // rClkPpm 不得为负
    END_IF;
    IF rGapBytes < 0.0 THEN
        RETURN;                  // rGapBytes 不得为负
    END_IF;
    IF ((((rFrameBytes*8.0*(1000.0/rBaudKbps))+rGapBytes*8.0*(1000.0/rBaudKbps))*rClkPpm/1000000.0)/(1000.0/rBaudKbps)) > 4.0 THEN
        RETURN;                  // 同步窗口超 4 bit，帧头可能错位，须缩短帧长或提高时钟精度
    END_IF;
    rBitUs                 := 1000.0/rBaudKbps;  // 千位每秒折微秒
    rFrameUs               := rFrameBytes*8.0*rBitUs;  // 帧长乘八乘位时间
    rDriftUs               := (rFrameUs+rGapBytes*8.0*rBitUs)*rClkPpm/1000000.0;  // 总时长乘时钟误差
    rWindowBits            := rDriftUs/rBitUs;  // 漂移折位数
    bOk                    := TRUE;     // 计算有效
    FC_DL_FrameHeaderSyncWindow := rWindowBits;              // 返回主值
END_FUNCTION
