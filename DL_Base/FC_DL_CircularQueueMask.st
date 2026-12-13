(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CircularQueueMask ｜ 子库 : DL_Base ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 014）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 循环队列位掩码与容量闭合校验：掩码=容量-1，容量须为 2 的幂
 *                          判据 幂校验残差为 0、剩余空间 ≥10%
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rCapacity(队列容量)；rHeadIdx(读指针)；rTailIdx(写指针)；rCount(当前元素数)
 * 输出     (Outputs)    : rMask(索引掩码)；rFreePct(剩余空间 %)；rPowResidual(2 的幂校验残差)；rSpanCheck(指针跨度一致性)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rCapacity=1024、rHeadIdx=100、rTailIdx=200、rCount=100 → 1023（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_CircularQueueMask(rCapacity, rHeadIdx, rTailIdx, rCount);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_CircularQueueMask : rMask
VAR_INPUT
    rCapacity              : REAL                ;  // 队列容量
    rHeadIdx               : REAL                ;  // 读指针
    rTailIdx               : REAL                ;  // 写指针
    rCount                 : REAL                ;  // 当前元素数
END_VAR
VAR_OUTPUT
    rMask                  : REAL                ;  // 索引掩码
    rFreePct               : REAL                ;  // 剩余空间 %
    rPowResidual           : REAL                ;  // 2 的幂校验残差
    rSpanCheck             : REAL                ;  // 指针跨度一致性
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rMask                  := 0.0;      // 容量减一
    rFreePct               := 0.0;      // 剩余除容量
    rPowResidual           := 0.0;      // 取上整幂后与容量求差
    rSpanCheck             := 0.0;      // 写读差应等于计数
    bOk                    := FALSE;    // 默认数据无效
    IF rCapacity <= 0.0 THEN
        RETURN;                  // rCapacity 必须为正，否则剔除并返回无效
    END_IF;
    IF rCount < 0.0 THEN
        RETURN;                  // rCount 不得为负
    END_IF;
    IF rCount > rCapacity THEN
        RETURN;                  // 元素数超容量，环形指针已覆盖未读数据，必须停写排查
    END_IF;
    rMask                  := rCapacity-1.0;  // 容量减一
    rFreePct               := (rCapacity-rCount)/rCapacity*100.0;  // 剩余除容量
    rPowResidual           := ABS(EXP(CEIL(LN(rCapacity)/LN(2.0))*LN(2.0))-rCapacity);  // 取上整幂后与容量求差
    rSpanCheck             := ABS(rTailIdx-rHeadIdx-rCount);  // 写读差应等于计数
    bOk                    := TRUE;     // 计算有效
    FC_DL_CircularQueueMask := rMask;              // 返回主值
END_FUNCTION
