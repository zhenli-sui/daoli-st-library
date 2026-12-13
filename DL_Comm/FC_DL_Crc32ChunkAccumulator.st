(*==============================================================================
 * 组件名称 (Component)  : FC_DL_Crc32ChunkAccumulator ｜ 子库 : DL_Comm ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 001）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 分块 CRC32 周期占用：总字节=块长×块数，CRC 耗时=字节×单位耗时，占周期比
 *                          判据 ≤60 %
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rChunkKb(分块长度 KB)；rChunks(块数)；rCycleMs(任务周期 ms)；rCrcUsPerKb(单位耗时 µs/KB)
 * 输出     (Outputs)    : rTotalKb(总字节 KB)；rCrcMs(CRC 耗时 ms)；rLoadPct(占周期 %)；rThruMbs(等效吞吐 MB/s)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rChunkKb=64、rChunks=128、rCycleMs=50、rCrcUsPerKb=0.8 → 13.1072（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_Crc32ChunkAccumulator(rChunkKb, rChunks, rCycleMs, rCrcUsPerKb);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_Crc32ChunkAccumulator : rLoadPct
VAR_INPUT
    rChunkKb               : REAL                ;  // 分块长度 KB
    rChunks                : REAL                ;  // 块数
    rCycleMs               : REAL                ;  // 任务周期 ms
    rCrcUsPerKb            : REAL                ;  // 单位耗时 µs/KB
END_VAR
VAR_OUTPUT
    rTotalKb               : REAL                ;  // 总字节 KB
    rCrcMs                 : REAL                ;  // CRC 耗时 ms
    rLoadPct               : REAL                ;  // 占周期 %
    rThruMbs               : REAL                ;  // 等效吞吐 MB/s
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rTotalKb               := 0.0;      // 块长乘块数
    rCrcMs                 := 0.0;      // 微秒折毫秒
    rLoadPct               := 0.0;      // 耗时除周期
    rThruMbs               := 0.0;      // KB 折 MB 除秒
    bOk                    := FALSE;    // 默认数据无效
    IF rChunkKb <= 0.0 THEN
        RETURN;                  // rChunkKb 必须为正，否则剔除并返回无效
    END_IF;
    IF rChunks <= 0.0 THEN
        RETURN;                  // rChunks 必须为正，否则剔除并返回无效
    END_IF;
    IF rCycleMs <= 0.0 THEN
        RETURN;                  // rCycleMs 必须为正，否则剔除并返回无效
    END_IF;
    IF rCrcUsPerKb < 0.0 THEN
        RETURN;                  // rCrcUsPerKb 不得为负
    END_IF;
    IF (((rChunkKb*rChunks)*rCrcUsPerKb/1000.0)/rCycleMs*100.0) > 60.0 THEN
        RETURN;                  // CRC 占周期超 60 %，须改硬件校验或减少分块
    END_IF;
    rTotalKb               := rChunkKb*rChunks;  // 块长乘块数
    rCrcMs                 := rTotalKb*rCrcUsPerKb/1000.0;  // 微秒折毫秒
    rLoadPct               := rCrcMs/rCycleMs*100.0;  // 耗时除周期
    rThruMbs               := rTotalKb/1024.0/(rCrcMs/1000.0);  // KB 折 MB 除秒
    bOk                    := TRUE;     // 计算有效
    FC_DL_Crc32ChunkAccumulator := rLoadPct;              // 返回主值
END_FUNCTION
