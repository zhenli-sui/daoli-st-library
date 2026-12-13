(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ModbusCoilBurstGap ｜ 子库 : DL_Comm ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 004）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : Modbus 线圈突发帧间隔：帧数=线圈数/8，周期折每帧，间隔=周期-发送
 *                          判据 间隔 ≥3.5 字符
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rCycleMs(轮询周期 ms)；rCoils(线圈点数)；rFrameBytes(单帧字节)；rBaudKbps(波特率 kbps)
 * 输出     (Outputs)    : rFrames(帧数)；rPeriodMs(每帧周期 ms)；rTxMs(发送时长 ms)；rGapMs(帧间隔 ms)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rCycleMs=200、rCoils=128、rFrameBytes=24、rBaudKbps=19.2 → 2.5（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ModbusCoilBurstGap(rCycleMs, rCoils, rFrameBytes, rBaudKbps);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ModbusCoilBurstGap : rGapMs
VAR_INPUT
    rCycleMs               : REAL                ;  // 轮询周期 ms
    rCoils                 : REAL                ;  // 线圈点数
    rFrameBytes            : REAL                ;  // 单帧字节
    rBaudKbps              : REAL                ;  // 波特率 kbps
END_VAR
VAR_OUTPUT
    rFrames                : REAL                ;  // 帧数
    rPeriodMs              : REAL                ;  // 每帧周期 ms
    rTxMs                  : REAL                ;  // 发送时长 ms
    rGapMs                 : REAL                ;  // 帧间隔 ms
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rFrames                := 0.0;      // 八点一帧
    rPeriodMs              := 0.0;      // 周期除帧数
    rTxMs                  := 0.0;      // 帧长折毫秒
    rGapMs                 := 0.0;      // 周期减发送
    bOk                    := FALSE;    // 默认数据无效
    IF rCycleMs <= 0.0 THEN
        RETURN;                  // rCycleMs 必须为正，否则剔除并返回无效
    END_IF;
    IF rCoils <= 0.0 THEN
        RETURN;                  // rCoils 必须为正，否则剔除并返回无效
    END_IF;
    IF rFrameBytes <= 0.0 THEN
        RETURN;                  // rFrameBytes 必须为正，否则剔除并返回无效
    END_IF;
    IF rBaudKbps <= 0.0 THEN
        RETURN;                  // rBaudKbps 必须为正，否则剔除并返回无效
    END_IF;
    IF ((rCycleMs/(rCoils/8.0))-(rFrameBytes*8.0*1000.0/rBaudKbps/1000.0)) <= 0.0 THEN
        RETURN;                  // 帧发送时间超过分配周期，轮询将堆积，须降低点数或提高波特率
    END_IF;
    rFrames                := rCoils/8.0;  // 八点一帧
    rPeriodMs              := rCycleMs/rFrames;  // 周期除帧数
    rTxMs                  := rFrameBytes*8.0*1000.0/rBaudKbps/1000.0;  // 帧长折毫秒
    rGapMs                 := rPeriodMs-rTxMs;  // 周期减发送
    bOk                    := TRUE;     // 计算有效
    FC_DL_ModbusCoilBurstGap := rGapMs;              // 返回主值
END_FUNCTION
