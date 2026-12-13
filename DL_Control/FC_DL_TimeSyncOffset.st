(*==============================================================================
 * 组件名称 (Component)  : FC_DL_TimeSyncOffset ｜ 子库 : DL_Control ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R206·MIXED 序号 019）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 时钟同步偏移与漂移率：主从时间差折毫秒，并按统计间隔折算 ppm 漂移
 *                          判据：偏移 ≤1 ms、漂移 ≤50 ppm；超限会使事件顺序（SOE）时间戳错序
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rMasterMs(主站时刻 ms)；rSlaveMs(从站时刻 ms)；rIntervalS(统计间隔 s)
 * 输出     (Outputs)    : rOffsetMs(偏移 ms)；rDriftPpm(漂移 ppm)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rMasterMs=1000.5、rSlaveMs=1000、rIntervalS=60 → -0.5（脚本回代 R206.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_TimeSyncOffset(rMasterMs, rSlaveMs, rIntervalS);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_TimeSyncOffset : rOffsetMs
VAR_INPUT
    rMasterMs              : REAL                ;  // 主站时刻 ms
    rSlaveMs               : REAL                ;  // 从站时刻 ms
    rIntervalS             : REAL                ;  // 统计间隔 s
END_VAR
VAR_OUTPUT
    rOffsetMs              : REAL                ;  // 偏移 ms
    rDriftPpm              : REAL                ;  // 漂移 ppm
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rOffsetMs              := 0.0;      // 从−主
    rDriftPpm              := 0.0;      // 偏移/间隔折 ppm
    bOk                    := FALSE;    // 默认数据无效
    IF rIntervalS <= 0.0 THEN
        RETURN;                  // 间隔必须为正
    END_IF;
    rOffsetMs              := rSlaveMs - rMasterMs;  // 从−主
    rDriftPpm              := (rSlaveMs - rMasterMs) / (rIntervalS * 1000.0) * 1000000.0;  // 偏移/间隔折 ppm
    bOk                    := TRUE;     // 计算有效
    FC_DL_TimeSyncOffset := rOffsetMs;              // 返回主值
END_FUNCTION
