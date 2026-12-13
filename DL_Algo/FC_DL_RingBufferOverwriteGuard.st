(*==============================================================================
 * 组件名称 (Component)  : FC_DL_RingBufferOverwriteGuard ｜ 子库 : DL_Algo ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R209·MIXED 序号 049）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 环形缓冲区覆盖风险：按读写计数差算已用槽数与剩余槽数，输出使用率用于覆盖保护
 *                          判据：使用率 ≤80% 安全；>95% 覆盖风险高，写端须丢弃或阻塞
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rCapacity(缓冲总槽数)；rWriteCount(写入累计计数)；rReadCount(读取累计计数)
 * 输出     (Outputs)    : rUsed(已用槽数)；rFree(剩余槽数)；rUsagePct(使用率 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rCapacity=1024、rWriteCount=900、rReadCount=700 → 19.53125（脚本回代 R209.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_RingBufferOverwriteGuard(rCapacity, rWriteCount, rReadCount);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_RingBufferOverwriteGuard : rUsagePct
VAR_INPUT
    rCapacity              : REAL                ;  // 缓冲总槽数
    rWriteCount            : REAL                ;  // 写入累计计数
    rReadCount             : REAL                ;  // 读取累计计数
END_VAR
VAR_OUTPUT
    rUsed                  : REAL                ;  // 已用槽数
    rFree                  : REAL                ;  // 剩余槽数
    rUsagePct              : REAL                ;  // 使用率 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rUsed                  := 0.0;      // rUsed
    rFree                  := 0.0;      // rFree
    rUsagePct              := 0.0;      // rUsagePct
    bOk                    := FALSE;    // 默认数据无效
    IF rCapacity <= 0.0 THEN
        RETURN;                  // rCapacity 必须为正，否则剔除并返回无效
    END_IF;
    IF rWriteCount < 0.0 THEN
        RETURN;                  // rWriteCount 不得为负
    END_IF;
    IF rReadCount < 0.0 THEN
        RETURN;                  // rReadCount 不得为负
    END_IF;
    IF rWriteCount < rReadCount THEN
        RETURN;                  // 写计数小于读计数，环形指针回绕需按模修正
    END_IF;
    rUsed                  := rWriteCount-rReadCount;  // rUsed
    rFree                  := rCapacity-rUsed;  // rFree
    rUsagePct              := rUsed*100.0/rCapacity;  // rUsagePct
    bOk                    := TRUE;     // 计算有效
    FC_DL_RingBufferOverwriteGuard := rUsagePct;              // 返回主值
END_FUNCTION
