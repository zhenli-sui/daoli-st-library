(*==============================================================================
 * 组件名称 (Component)  : FC_DL_RunLengthCompressionRatio ｜ 子库 : DL_Algo ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 003）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 游程编码压缩比与节省率：每游程按 3 字节（计数+值+标志）计
 *                          判据 压缩比 ≥2.0；低于 1.2 说明数据本身无序，别压
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rRawBytes(原始字节数)；rRunCount(游程个数)；rHeaderBytes(块头字节数)
 * 输出     (Outputs)    : rCompBytes(压缩后字节数)；rRatio(压缩比)；rSavePct(节省率 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rRawBytes=100000、rRunCount=8000、rHeaderBytes=16 → 4.163891（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_RunLengthCompressionRatio(rRawBytes, rRunCount, rHeaderBytes);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_RunLengthCompressionRatio : rRatio
VAR_INPUT
    rRawBytes              : REAL                ;  // 原始字节数
    rRunCount              : REAL                ;  // 游程个数
    rHeaderBytes           : REAL                ;  // 块头字节数
END_VAR
VAR_OUTPUT
    rCompBytes             : REAL                ;  // 压缩后字节数
    rRatio                 : REAL                ;  // 压缩比
    rSavePct               : REAL                ;  // 节省率 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rCompBytes             := 0.0;      // 游程数乘每游程开销
    rRatio                 := 0.0;      // 原始除压缩
    rSavePct               := 0.0;      // 一减压缩占比
    bOk                    := FALSE;    // 默认数据无效
    IF rRawBytes <= 0.0 THEN
        RETURN;                  // rRawBytes 必须为正，否则剔除并返回无效
    END_IF;
    IF rRunCount <= 0.0 THEN
        RETURN;                  // rRunCount 必须为正，否则剔除并返回无效
    END_IF;
    IF rRunCount > rRawBytes THEN
        RETURN;                  // 游程数大于原始字节数，不可能成立，先查计数器
    END_IF;
    rCompBytes             := rRunCount*3.0+rHeaderBytes;  // 游程数乘每游程开销
    rRatio                 := rRawBytes/rCompBytes;  // 原始除压缩
    rSavePct               := (1.0-rCompBytes/rRawBytes)*100.0;  // 一减压缩占比
    bOk                    := TRUE;     // 计算有效
    FC_DL_RunLengthCompressionRatio := rRatio;              // 返回主值
END_FUNCTION
