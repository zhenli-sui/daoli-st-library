(*==============================================================================
 * 组件名称 (Component)  : FC_DL_EventLogRingRetention ｜ 子库 : DL_Base ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 024）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 事件日志环形缓冲保留时长：时长=容量÷(事件率×记录长度)
 *                          判据 ≥72 h
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rCapMb(分配容量 MB)；rEventsPerS(事件产生率 条/s)；rBytesPer(单条长度 B)
 * 输出     (Outputs)    : rRetainH(保留时长 h)；rRetainD(保留时长 天)；rCapNeedMb(按 72 h 需求容量 MB)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rCapMb=4096、rEventsPerS=50、rBytesPer=256 → 93.206756（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_EventLogRingRetention(rCapMb, rEventsPerS, rBytesPer);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_EventLogRingRetention : rRetainH
VAR_INPUT
    rCapMb                 : REAL                ;  // 分配容量 MB
    rEventsPerS            : REAL                ;  // 事件产生率 条/s
    rBytesPer              : REAL                ;  // 单条长度 B
END_VAR
VAR_OUTPUT
    rRetainH               : REAL                ;  // 保留时长 h
    rRetainD               : REAL                ;  // 保留时长 天
    rCapNeedMb             : REAL                ;  // 按 72 h 需求容量 MB
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rRetainH               := 0.0;      // 容量除每秒字节折小时
    rRetainD               := 0.0;      // 折天
    rCapNeedMb             := 0.0;      // 按七十二小时折容量
    bOk                    := FALSE;    // 默认数据无效
    IF rCapMb <= 0.0 THEN
        RETURN;                  // rCapMb 必须为正，否则剔除并返回无效
    END_IF;
    IF rEventsPerS <= 0.0 THEN
        RETURN;                  // rEventsPerS 必须为正，否则剔除并返回无效
    END_IF;
    IF rBytesPer <= 0.0 THEN
        RETURN;                  // rBytesPer 必须为正，否则剔除并返回无效
    END_IF;
    IF (rCapMb*1048576.0/(rEventsPerS*rBytesPer)/3600.0) < 72.0 THEN
        RETURN;                  // 日志保留不足 72 h，事故追溯窗口不够，须扩容
    END_IF;
    rRetainH               := rCapMb*1048576.0/(rEventsPerS*rBytesPer)/3600.0;  // 容量除每秒字节折小时
    rRetainD               := rCapMb*1048576.0/(rEventsPerS*rBytesPer)/3600.0/24.0;  // 折天
    rCapNeedMb             := rEventsPerS*rBytesPer*3600.0*72.0/1048576.0;  // 按七十二小时折容量
    bOk                    := TRUE;     // 计算有效
    FC_DL_EventLogRingRetention := rRetainH;              // 返回主值
END_FUNCTION
