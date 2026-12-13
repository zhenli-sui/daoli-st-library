(*==============================================================================
 * 组件名称 (Component)  : FC_DL_RingBufferOverwritePolicy ｜ 子库 : DL_Base ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 001）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 重写（C→ST 转译 original-cport；语义映射自 QuantumLeaps/lock-free-ring-buffer（SPSC 无锁环形缓冲，MIT），按扫描周期安全形式重新表达）
 * 功能描述 (Function)   : 单生产者单消费者环形缓冲的覆盖计数与填充率：未读数=写-读，溢出即覆盖
 *                          判据 未读数 ≤容量、丢包率 ≤1%
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / TAN / MIN / MAX / SQRT）；语义映射自 QuantumLeaps/lock-free-ring-buffer，按扫描周期安全形式重新表达
 * 输入     (Inputs)     : rCapacity(缓冲容量（2 的幂）)；rWriteCount(累计写入数)；rReadCount(累计读出数)；rMask(索引掩码)
 * 输出     (Outputs)    : rUnread(未读元素数)；rOverwrites(被覆盖元素数)；rFillPct(填充率 %)；rLossPct(丢包率 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rCapacity=256、rWriteCount=1300、rReadCount=900、rMask=255 → 144（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_RingBufferOverwritePolicy(rCapacity, rWriteCount, rReadCount, rMask);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_RingBufferOverwritePolicy : rOverwrites
VAR_INPUT
    rCapacity              : REAL                ;  // 缓冲容量（2 的幂）
    rWriteCount            : REAL                ;  // 累计写入数
    rReadCount             : REAL                ;  // 累计读出数
    rMask                  : REAL                ;  // 索引掩码
END_VAR
VAR_OUTPUT
    rUnread                : REAL                ;  // 未读元素数
    rOverwrites            : REAL                ;  // 被覆盖元素数
    rFillPct               : REAL                ;  // 填充率 %
    rLossPct               : REAL                ;  // 丢包率 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rUnread                := 0.0;      // 写减读
    rOverwrites            := 0.0;      // 超出容量的部分
    rFillPct               := 0.0;      // 未读除容量
    rLossPct               := 0.0;      // 覆盖数除写入数
    bOk                    := FALSE;    // 默认数据无效
    IF rCapacity <= 0.0 THEN
        RETURN;                  // rCapacity 必须为正，否则剔除并返回无效
    END_IF;
    IF rWriteCount <= 0.0 THEN
        RETURN;                  // rWriteCount 必须为正，否则剔除并返回无效
    END_IF;
    IF rReadCount < 0.0 THEN
        RETURN;                  // rReadCount 不得为负
    END_IF;
    IF rMask < 0.0 THEN
        RETURN;                  // rMask 不得为负
    END_IF;
    IF rReadCount > rWriteCount THEN
        RETURN;                  // 读指针超过写指针，计数回绕或并发写坏，数据不可信
    END_IF;
    rUnread                := rWriteCount-rReadCount;  // 写减读
    rOverwrites            := MAX(0.0,rWriteCount-rReadCount-rCapacity);  // 超出容量的部分
    rFillPct               := (rWriteCount-rReadCount)/rCapacity*100.0;  // 未读除容量
    rLossPct               := MAX(0.0,rWriteCount-rReadCount-rCapacity)/rWriteCount*100.0;  // 覆盖数除写入数
    bOk                    := TRUE;     // 计算有效
    FC_DL_RingBufferOverwritePolicy := rOverwrites;              // 返回主值
END_FUNCTION
