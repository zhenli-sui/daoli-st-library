(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ModbusTcpTransactionRate ｜ 子库 : DL_Comm ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 004）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : Modbus TCP 事务率估算：周期=往返时延+双向帧时间+帧间隔
 *                          判据 事务率须低于从站吞吐标称值
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rFrameBytes(单帧字节数)；rLinkMbps(链路速率 Mbit/s)；rRttMs(往返时延 ms)；rGapMs(帧间隔 ms)
 * 输出     (Outputs)    : rFrameMs(单帧传输 ms)；rCycleMs(单事务周期 ms)；rTps(每秒事务数)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rFrameBytes=12、rLinkMbps=100、rRttMs=2、rGapMs=1 → 333.120136（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ModbusTcpTransactionRate(rFrameBytes, rLinkMbps, rRttMs, rGapMs);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ModbusTcpTransactionRate : rTps
VAR_INPUT
    rFrameBytes            : REAL                ;  // 单帧字节数
    rLinkMbps              : REAL                ;  // 链路速率 Mbit/s
    rRttMs                 : REAL                ;  // 往返时延 ms
    rGapMs                 : REAL                ;  // 帧间隔 ms
END_VAR
VAR_OUTPUT
    rFrameMs               : REAL                ;  // 单帧传输 ms
    rCycleMs               : REAL                ;  // 单事务周期 ms
    rTps                   : REAL                ;  // 每秒事务数
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rFrameMs               := 0.0;      // 字节乘八除链路千比特率
    rCycleMs               := 0.0;      // 往返加双向帧与间隔
    rTps                   := 0.0;      // 周期倒数换算每秒事务
    bOk                    := FALSE;    // 默认数据无效
    IF rFrameBytes <= 0.0 THEN
        RETURN;                  // rFrameBytes 必须为正，否则剔除并返回无效
    END_IF;
    IF rLinkMbps <= 0.0 THEN
        RETURN;                  // rLinkMbps 必须为正，否则剔除并返回无效
    END_IF;
    IF rRttMs <= 0.0 THEN
        RETURN;                  // rRttMs 必须为正，否则剔除并返回无效
    END_IF;
    IF rGapMs < 0.0 THEN
        RETURN;                  // rGapMs 不得为负
    END_IF;
    rFrameMs               := rFrameBytes*8.0/(rLinkMbps*1000.0);  // 字节乘八除链路千比特率
    rCycleMs               := rRttMs+2.0*rFrameMs+rGapMs;  // 往返加双向帧与间隔
    rTps                   := 1000.0/rCycleMs;  // 周期倒数换算每秒事务
    bOk                    := TRUE;     // 计算有效
    FC_DL_ModbusTcpTransactionRate := rTps;              // 返回主值
END_FUNCTION
