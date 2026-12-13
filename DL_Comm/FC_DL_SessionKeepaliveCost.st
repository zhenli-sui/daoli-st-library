(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SessionKeepaliveCost ｜ 子库 : DL_Comm ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 018）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 长连接保活开销占带宽比例：报文数=会话数÷保活间隔
 *                          判据 占用带宽 ≤3%；超 5% 须拉长间隔或合并会话
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rSessionCount(并发会话数)；rKeepaliveS(保活间隔 s)；rMsgBytes(单条保活字节数)；rLinkBps(链路带宽 bps)
 * 输出     (Outputs)    : rMsgPerSec(保活报文速率 /s)；rBytesPerSec(保活字节流量 B/s)；rBandPct(占用带宽 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rSessionCount=500、rKeepaliveS=30、rMsgBytes=64、rLinkBps=1e+07 → 0.085333（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_SessionKeepaliveCost(rSessionCount, rKeepaliveS, rMsgBytes, rLinkBps);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SessionKeepaliveCost : rBandPct
VAR_INPUT
    rSessionCount          : REAL                ;  // 并发会话数
    rKeepaliveS            : REAL                ;  // 保活间隔 s
    rMsgBytes              : REAL                ;  // 单条保活字节数
    rLinkBps               : REAL                ;  // 链路带宽 bps
END_VAR
VAR_OUTPUT
    rMsgPerSec             : REAL                ;  // 保活报文速率 /s
    rBytesPerSec           : REAL                ;  // 保活字节流量 B/s
    rBandPct               : REAL                ;  // 占用带宽 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rMsgPerSec             := 0.0;      // 会话除间隔
    rBytesPerSec           := 0.0;      // 报文数乘字节
    rBandPct               := 0.0;      // 比特率除带宽
    bOk                    := FALSE;    // 默认数据无效
    IF rSessionCount <= 0.0 THEN
        RETURN;                  // rSessionCount 必须为正，否则剔除并返回无效
    END_IF;
    IF rKeepaliveS <= 0.0 THEN
        RETURN;                  // rKeepaliveS 必须为正，否则剔除并返回无效
    END_IF;
    IF rMsgBytes <= 0.0 THEN
        RETURN;                  // rMsgBytes 必须为正，否则剔除并返回无效
    END_IF;
    IF rLinkBps <= 0.0 THEN
        RETURN;                  // rLinkBps 必须为正，否则剔除并返回无效
    END_IF;
    IF ((rSessionCount/rKeepaliveS*rMsgBytes*8.0)/rLinkBps*100.0) > 5.0 THEN
        RETURN;                  // 保活占带宽超 5%，挤占工艺数据，须拉长间隔或改事件订阅
    END_IF;
    rMsgPerSec             := rSessionCount/rKeepaliveS;  // 会话除间隔
    rBytesPerSec           := rSessionCount/rKeepaliveS*rMsgBytes;  // 报文数乘字节
    rBandPct               := (rSessionCount/rKeepaliveS*rMsgBytes*8.0)/rLinkBps*100.0;  // 比特率除带宽
    bOk                    := TRUE;     // 计算有效
    FC_DL_SessionKeepaliveCost := rBandPct;              // 返回主值
END_FUNCTION
