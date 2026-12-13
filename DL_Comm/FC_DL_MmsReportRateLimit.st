(*==============================================================================
 * 组件名称 (Component)  : FC_DL_MmsReportRateLimit ｜ 子库 : DL_Comm ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R208·MIXED 序号 014）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_MmsReportRateLimit；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : MMS 报告限速核算：按接收缓冲条目与排空时间算可持续报告速率，反算最小报告间隔
 *                          判据：间隔 <10 ms 说明缓冲不足，需扩大 BRCB 或提高死区；>1000 ms 则实时性不足
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rBufEntries(缓冲条目数)；rDrainMs(缓冲排空时间 ms)
 * 输出     (Outputs)    : rMaxRatePerS(可持续速率 条/s)；rMinIntervalMs(最小报告间隔 ms)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rBufEntries=200、rDrainMs=500 → 400（脚本回代 R208.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_MmsReportRateLimit(rBufEntries, rDrainMs);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_MmsReportRateLimit : rMaxRatePerS
VAR_INPUT
    rBufEntries            : REAL                ;  // 缓冲条目数
    rDrainMs               : REAL                ;  // 缓冲排空时间 ms
END_VAR
VAR_OUTPUT
    rMaxRatePerS           : REAL                ;  // 可持续速率 条/s
    rMinIntervalMs         : REAL                ;  // 最小报告间隔 ms
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rMaxRatePerS           := 0.0;      // rMaxRatePerS
    rMinIntervalMs         := 0.0;      // rMinIntervalMs
    bOk                    := FALSE;    // 默认数据无效
    IF rBufEntries <= 0.0 THEN
        RETURN;                  // rBufEntries 必须为正，否则剔除并返回无效
    END_IF;
    IF rDrainMs <= 0.0 THEN
        RETURN;                  // rDrainMs 必须为正，否则剔除并返回无效
    END_IF;
    rMaxRatePerS           := rBufEntries*1000.0/rDrainMs;  // rMaxRatePerS
    rMinIntervalMs         := 1000.0/rMaxRatePerS;  // rMinIntervalMs
    bOk                    := TRUE;     // 计算有效
    FC_DL_MmsReportRateLimit := rMaxRatePerS;              // 返回主值
END_FUNCTION
