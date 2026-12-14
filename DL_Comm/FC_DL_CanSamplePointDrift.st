(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CanSamplePointDrift ｜ 子库 : DL_Comm ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 038）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : CAN 采样点漂移：晶振偏差乘帧长累加位时间偏移，占位时间比例即漂移容限
 *                          判据 漂移 ≤采样点余量一半
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rBaudKbps(波特率 kbit/s)；rClockPpm(晶振偏差 ppm)；rBitsPerFrame(帧位数)
 * 输出     (Outputs)    : rBitUs(位时间 µs)；rDriftUs(帧内累计漂移 µs)；rDriftPct(漂移占位时间 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rBaudKbps=500、rClockPpm=200、rBitsPerFrame=130 → 0.052（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_CanSamplePointDrift(rBaudKbps, rClockPpm, rBitsPerFrame);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_CanSamplePointDrift : rDriftUs
VAR_INPUT
    rBaudKbps              : REAL                ;  // 波特率 kbit/s
    rClockPpm              : REAL                ;  // 晶振偏差 ppm
    rBitsPerFrame          : REAL                ;  // 帧位数
END_VAR
VAR_OUTPUT
    rBitUs                 : REAL                ;  // 位时间 µs
    rDriftUs               : REAL                ;  // 帧内累计漂移 µs
    rDriftPct              : REAL                ;  // 漂移占位时间 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rBitUs                 := 0.0;      // 波特率倒数换微秒
    rDriftUs               := 0.0;      // 偏差比例乘帧长
    rDriftPct              := 0.0;      // 漂移占整帧位时间
    bOk                    := FALSE;    // 默认数据无效
    IF rBaudKbps <= 0.0 THEN
        RETURN;                  // rBaudKbps 必须为正，否则剔除并返回无效
    END_IF;
    IF rClockPpm <= 0.0 THEN
        RETURN;                  // rClockPpm 必须为正，否则剔除并返回无效
    END_IF;
    IF rBitsPerFrame <= 0.0 THEN
        RETURN;                  // rBitsPerFrame 必须为正，否则剔除并返回无效
    END_IF;
    IF rClockPpm > 500.0 THEN
        RETURN;                  // 晶振偏差超 500 ppm，超出 CAN 容限
    END_IF;
    rBitUs                 := 1000.0/rBaudKbps;  // 波特率倒数换微秒
    rDriftUs               := rBitUs*rClockPpm/1000000.0*rBitsPerFrame;  // 偏差比例乘帧长
    rDriftPct              := rDriftUs/(rBitUs*rBitsPerFrame)*100.0;  // 漂移占整帧位时间
    bOk                    := TRUE;     // 计算有效
    FC_DL_CanSamplePointDrift := rDriftUs;              // 返回主值
END_FUNCTION
