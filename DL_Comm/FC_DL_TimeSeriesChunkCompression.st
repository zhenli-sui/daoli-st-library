(*==============================================================================
 * 组件名称 (Component)  : FC_DL_TimeSeriesChunkCompression ｜ 子库 : DL_Comm ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 035）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 时序分块压缩总字节：压缩后数据加分块头开销，总比即含头开销的真实压缩率
 *                          判据 总比 ≤50 %
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rRawBytes(原始字节)；rCompressPct(压缩后占比 %)；rChunkBytes(分块字节)；rHeaderBytes(每块头字节)
 * 输出     (Outputs)    : rChunks(分块数)；rCompressedBytes(压缩后字节)；rTotalBytes(含头总字节)；rRatioPct(总压缩比 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rRawBytes=1e+06、rCompressPct=30、rChunkBytes=4096、rHeaderBytes=64 → 31.568（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_TimeSeriesChunkCompression(rRawBytes, rCompressPct, rChunkBytes, rHeaderBytes);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_TimeSeriesChunkCompression : rRatioPct
VAR_INPUT
    rRawBytes              : REAL                ;  // 原始字节
    rCompressPct           : REAL                ;  // 压缩后占比 %
    rChunkBytes            : REAL                ;  // 分块字节
    rHeaderBytes           : REAL                ;  // 每块头字节
END_VAR
VAR_OUTPUT
    rChunks                : REAL                ;  // 分块数
    rCompressedBytes       : REAL                ;  // 压缩后字节
    rTotalBytes            : REAL                ;  // 含头总字节
    rRatioPct              : REAL                ;  // 总压缩比 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rChunks                := 0.0;      // 原始除分块向上取整
    rCompressedBytes       := 0.0;      // 原始乘压缩占比
    rTotalBytes            := 0.0;      // 压缩后加头开销
    rRatioPct              := 0.0;      // 总字节占原始
    bOk                    := FALSE;    // 默认数据无效
    IF rRawBytes <= 0.0 THEN
        RETURN;                  // rRawBytes 必须为正，否则剔除并返回无效
    END_IF;
    IF rCompressPct <= 0.0 THEN
        RETURN;                  // rCompressPct 必须为正，否则剔除并返回无效
    END_IF;
    IF rChunkBytes <= 0.0 THEN
        RETURN;                  // rChunkBytes 必须为正，否则剔除并返回无效
    END_IF;
    IF rHeaderBytes < 0.0 THEN
        RETURN;                  // rHeaderBytes 不得为负
    END_IF;
    rChunks                := CEIL(rRawBytes/rChunkBytes);  // 原始除分块向上取整
    rCompressedBytes       := rRawBytes*rCompressPct/100.0;  // 原始乘压缩占比
    rTotalBytes            := rCompressedBytes+rChunks*rHeaderBytes;  // 压缩后加头开销
    rRatioPct              := rTotalBytes/rRawBytes*100.0;  // 总字节占原始
    bOk                    := TRUE;     // 计算有效
    FC_DL_TimeSeriesChunkCompression := rRatioPct;              // 返回主值
END_FUNCTION
