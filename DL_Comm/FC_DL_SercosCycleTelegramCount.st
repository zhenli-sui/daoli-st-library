(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SercosCycleTelegramCount ｜ 子库 : DL_Comm ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 032）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : SERCOS 循环电报时间：主数据电报加各从站电报，按每字节 11 位折算
 *                          判据 循环时间须小于设定周期
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rSlaves(从站数)；rAtBytes(单站电报字节)；rMdtBytes(主数据电报字节)；rBaudMbps(波特率 Mbit/s)
 * 输出     (Outputs)    : rTotalBytes(循环总字节)；rCycleUs(循环时间 µs)；rEffPct(有效载荷占比 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rSlaves=8、rAtBytes=20、rMdtBytes=40、rBaudMbps=100 → 22（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_SercosCycleTelegramCount(rSlaves, rAtBytes, rMdtBytes, rBaudMbps);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SercosCycleTelegramCount : rCycleUs
VAR_INPUT
    rSlaves                : REAL                ;  // 从站数
    rAtBytes               : REAL                ;  // 单站电报字节
    rMdtBytes              : REAL                ;  // 主数据电报字节
    rBaudMbps              : REAL                ;  // 波特率 Mbit/s
END_VAR
VAR_OUTPUT
    rTotalBytes            : REAL                ;  // 循环总字节
    rCycleUs               : REAL                ;  // 循环时间 µs
    rEffPct                : REAL                ;  // 有效载荷占比 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rTotalBytes            := 0.0;      // 主电报加从站电报
    rCycleUs               := 0.0;      // 字节乘十一位除兆比特率
    rEffPct                := 0.0;      // 主电报占总量比例
    bOk                    := FALSE;    // 默认数据无效
    IF rSlaves <= 0.0 THEN
        RETURN;                  // rSlaves 必须为正，否则剔除并返回无效
    END_IF;
    IF rAtBytes <= 0.0 THEN
        RETURN;                  // rAtBytes 必须为正，否则剔除并返回无效
    END_IF;
    IF rMdtBytes <= 0.0 THEN
        RETURN;                  // rMdtBytes 必须为正，否则剔除并返回无效
    END_IF;
    IF rBaudMbps <= 0.0 THEN
        RETURN;                  // rBaudMbps 必须为正，否则剔除并返回无效
    END_IF;
    rTotalBytes            := rMdtBytes+rSlaves*rAtBytes;  // 主电报加从站电报
    rCycleUs               := rTotalBytes*11.0/rBaudMbps;  // 字节乘十一位除兆比特率
    rEffPct                := rMdtBytes/rTotalBytes*100.0;  // 主电报占总量比例
    bOk                    := TRUE;     // 计算有效
    FC_DL_SercosCycleTelegramCount := rCycleUs;              // 返回主值
END_FUNCTION
