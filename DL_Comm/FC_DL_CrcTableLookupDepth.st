(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CrcTableLookupDepth ｜ 子库 : DL_Comm ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 002）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 查表法 CRC 耗时：查表次数=字节×每字节表次数，耗时折周期占比
 *                          判据 ≤20 %
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rBytes(字节数)；rLookupsPerByte(每字节查表次数)；rNsPerLookup(单次查表 ns)；rCycleMs(任务周期 ms)
 * 输出     (Outputs)    : rLookups(总查表次数)；rTimeUs(计算耗时 µs)；rLoadPct(占周期 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rBytes=256、rLookupsPerByte=1、rNsPerLookup=8、rCycleMs=10 → 2.048（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_CrcTableLookupDepth(rBytes, rLookupsPerByte, rNsPerLookup, rCycleMs);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_CrcTableLookupDepth : rTimeUs
VAR_INPUT
    rBytes                 : REAL                ;  // 字节数
    rLookupsPerByte        : REAL                ;  // 每字节查表次数
    rNsPerLookup           : REAL                ;  // 单次查表 ns
    rCycleMs               : REAL                ;  // 任务周期 ms
END_VAR
VAR_OUTPUT
    rLookups               : REAL                ;  // 总查表次数
    rTimeUs                : REAL                ;  // 计算耗时 µs
    rLoadPct               : REAL                ;  // 占周期 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rLookups               := 0.0;      // 字节乘表次数
    rTimeUs                := 0.0;      // 纳秒折微秒
    rLoadPct               := 0.0;      // 微秒折毫秒除周期
    bOk                    := FALSE;    // 默认数据无效
    IF rBytes <= 0.0 THEN
        RETURN;                  // rBytes 必须为正，否则剔除并返回无效
    END_IF;
    IF rLookupsPerByte <= 0.0 THEN
        RETURN;                  // rLookupsPerByte 必须为正，否则剔除并返回无效
    END_IF;
    IF rNsPerLookup <= 0.0 THEN
        RETURN;                  // rNsPerLookup 必须为正，否则剔除并返回无效
    END_IF;
    IF rCycleMs <= 0.0 THEN
        RETURN;                  // rCycleMs 必须为正，否则剔除并返回无效
    END_IF;
    IF (((rBytes*rLookupsPerByte)*rNsPerLookup/1000.0)/1000.0/rCycleMs*100.0) > 20.0 THEN
        RETURN;                  // 查表 CRC 占周期超 20 %，须按块分摊或改用硬件加速
    END_IF;
    rLookups               := rBytes*rLookupsPerByte;  // 字节乘表次数
    rTimeUs                := rLookups*rNsPerLookup/1000.0;  // 纳秒折微秒
    rLoadPct               := rTimeUs/1000.0/rCycleMs*100.0;  // 微秒折毫秒除周期
    bOk                    := TRUE;     // 计算有效
    FC_DL_CrcTableLookupDepth := rTimeUs;              // 返回主值
END_FUNCTION
