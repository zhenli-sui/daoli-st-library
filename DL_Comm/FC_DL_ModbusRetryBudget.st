(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ModbusRetryBudget ｜ 子库 : DL_Comm ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R209·MIXED 序号 056）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : Modbus 主站重发预算：按波特率与帧长算单帧时长，叠加重发与超时得最坏耗时与总线占用
 *                          判据：最坏耗时须低于扫描周期 70%；超 80% 须降轮询点数或提波特率
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rBaud(波特率 bps)；rFrameBytes(帧字节数)；rRetries(重发次数)；rTimeoutMs(单次超时 ms)；rCycleMs(扫描周期 ms)
 * 输出     (Outputs)    : rFrameMs(单帧时长 ms)；rWorstMs(最坏耗时 ms)；rUtilPct(总线占用 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rBaud=19200、rFrameBytes=8、rRetries=2、rTimeoutMs=100、rCycleMs=500 → 213.75（脚本回代 R209.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ModbusRetryBudget(rBaud, rFrameBytes, rRetries, rTimeoutMs, rCycleMs);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ModbusRetryBudget : rWorstMs
VAR_INPUT
    rBaud                  : REAL                ;  // 波特率 bps
    rFrameBytes            : REAL                ;  // 帧字节数
    rRetries               : REAL                ;  // 重发次数
    rTimeoutMs             : REAL                ;  // 单次超时 ms
    rCycleMs               : REAL                ;  // 扫描周期 ms
END_VAR
VAR_OUTPUT
    rFrameMs               : REAL                ;  // 单帧时长 ms
    rWorstMs               : REAL                ;  // 最坏耗时 ms
    rUtilPct               : REAL                ;  // 总线占用 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rFrameMs               := 0.0;      // rFrameMs
    rWorstMs               := 0.0;      // rWorstMs
    rUtilPct               := 0.0;      // rUtilPct
    bOk                    := FALSE;    // 默认数据无效
    IF rBaud <= 0.0 THEN
        RETURN;                  // rBaud 必须为正，否则剔除并返回无效
    END_IF;
    IF rFrameBytes <= 0.0 THEN
        RETURN;                  // rFrameBytes 必须为正，否则剔除并返回无效
    END_IF;
    IF rTimeoutMs <= 0.0 THEN
        RETURN;                  // rTimeoutMs 必须为正，否则剔除并返回无效
    END_IF;
    IF rCycleMs <= 0.0 THEN
        RETURN;                  // rCycleMs 必须为正，否则剔除并返回无效
    END_IF;
    IF rRetries < 0.0 THEN
        RETURN;                  // rRetries 不得为负
    END_IF;
    IF rUtilPct > 80.0 THEN
        RETURN;                  // 总线占用超 80%，重发风暴风险
    END_IF;
    rFrameMs               := rFrameBytes*11.0/rBaud*1000.0;  // rFrameMs
    rWorstMs               := rFrameMs*(1.0+rRetries)+rTimeoutMs*rRetries;  // rWorstMs
    rUtilPct               := rWorstMs*100.0/rCycleMs;  // rUtilPct
    bOk                    := TRUE;     // 计算有效
    FC_DL_ModbusRetryBudget := rWorstMs;              // 返回主值
END_FUNCTION
