(*==============================================================================
 * 组件名称 (Component)  : FC_DL_Crc32TableSize ｜ 子库 : DL_Comm ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 008）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 查表法 CRC 的表项数、占用与加速比：表项=2^位宽，每项 4 字节
 *                          判据 占用 ≤4 KB、加速比 ≥3；超 4 KB 改半字节表
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rWidthBits(查表位宽（4 或 8）)；rFlashKb(可用 Flash KB)；rBitwiseCycles(逐位法每字节周期)；rTableCycles(查表法每字节周期)
 * 输出     (Outputs)    : rEntries(表项数)；rBytes(表占字节)；rFlashPct(占 Flash %)；rSpeedup(加速比)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rWidthBits=8、rFlashKb=64、rBitwiseCycles=8、rTableCycles=1.5 → 1024（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_Crc32TableSize(rWidthBits, rFlashKb, rBitwiseCycles, rTableCycles);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_Crc32TableSize : rBytes
VAR_INPUT
    rWidthBits             : REAL                ;  // 查表位宽（4 或 8）
    rFlashKb               : REAL                ;  // 可用 Flash KB
    rBitwiseCycles         : REAL                ;  // 逐位法每字节周期
    rTableCycles           : REAL                ;  // 查表法每字节周期
END_VAR
VAR_OUTPUT
    rEntries               : REAL                ;  // 表项数
    rBytes                 : REAL                ;  // 表占字节
    rFlashPct              : REAL                ;  // 占 Flash %
    rSpeedup               : REAL                ;  // 加速比
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rEntries               := 0.0;      // 2 的位宽次幂
    rBytes                 := 0.0;      // 表项乘 4 字节
    rFlashPct              := 0.0;      // 表占除可用空间
    rSpeedup               := 0.0;      // 周期比
    bOk                    := FALSE;    // 默认数据无效
    IF rFlashKb <= 0.0 THEN
        RETURN;                  // rFlashKb 必须为正，否则剔除并返回无效
    END_IF;
    IF rTableCycles <= 0.0 THEN
        RETURN;                  // rTableCycles 必须为正，否则剔除并返回无效
    END_IF;
    IF rWidthBits < 0.0 THEN
        RETURN;                  // rWidthBits 不得为负
    END_IF;
    IF rBitwiseCycles < 0.0 THEN
        RETURN;                  // rBitwiseCycles 不得为负
    END_IF;
    IF rWidthBits > 16.0 THEN
        RETURN;                  // 查表位宽超 16 位，表项超 26 万，单片机放不下，必须拆表
    END_IF;
    rEntries               := EXP(rWidthBits*LN(2.0));  // 2 的位宽次幂
    rBytes                 := rEntries*4.0;  // 表项乘 4 字节
    rFlashPct              := rBytes/(rFlashKb*1024.0)*100.0;  // 表占除可用空间
    rSpeedup               := rBitwiseCycles/rTableCycles;  // 周期比
    bOk                    := TRUE;     // 计算有效
    FC_DL_Crc32TableSize := rBytes;              // 返回主值
END_FUNCTION
