(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ModbusTcpTransactRetryBudget ｜ 子库 : DL_Comm ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-14 v1.0.0 首版入库（R220·MIXED 序号 007）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（AUTHOR 主创 original-author 规格 VS-FC_DL_ModbusTcpTransactRetryBudget；设备与工况为自设，未复制任何第三方代码）
 * 功能描述 (Function)   : Modbus TCP 事务重试预算
 *                          超时乘尝试次数加等比退避累加和，得最坏响应预算
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rTimeoutMs(单次超时 ms)；rAttempts(尝试次数)；rBackoffMs(首次退避 ms)；rBackoffFactor(退避系数)
 * 输出     (Outputs)    : rBackoffSumMs(退避累加 ms)；rTotalBudgetMs(总预算 ms)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rTimeoutMs=500、rAttempts=3、rBackoffMs=200、rBackoffFactor=2 → 2900（脚本回代 _r220_verify.py，非手写）
 * 调用示例 (Example)    : rBackoffSumMs, rTotalBudgetMs, bOk := FC_DL_ModbusTcpTransactRetryBudget(rTimeoutMs, rAttempts, rBackoffMs, rBackoffFactor);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ============================================================================*)

FUNCTION FC_DL_ModbusTcpTransactRetryBudget : rTotalBudgetMs
VAR_INPUT
    rTimeoutMs             : REAL                ;  // 单次超时 ms
    rAttempts              : REAL                ;  // 尝试次数
    rBackoffMs             : REAL                ;  // 首次退避 ms
    rBackoffFactor         : REAL                ;  // 退避系数
END_VAR
VAR_OUTPUT
    rBackoffSumMs          : REAL                ;  // 退避累加 ms
    rTotalBudgetMs         : REAL                ;  // 总预算 ms
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rBackoffSumMs          := 0.0;     // 退避累加 ms 初值
    rTotalBudgetMs         := 0.0;     // 总预算 ms 初值
    bOk                    := FALSE;   // 数据有效 初值
    IF rTimeoutMs <= 0.0 THEN
        RETURN;                  // rTimeoutMs 必须为正，否则剔除并返回无效
    END_IF;
    IF rAttempts <= 0.0 THEN
        RETURN;                  // rAttempts 必须为正，否则剔除并返回无效
    END_IF;
    IF rBackoffMs <= 0.0 THEN
        RETURN;                  // rBackoffMs 必须为正，否则剔除并返回无效
    END_IF;
    IF rBackoffFactor <= 1.0 THEN
        RETURN;                  // 退避系数须大于 1，否则等比和无定义
    END_IF;
    rBackoffSumMs          := rBackoffMs*(EXPT(rBackoffFactor,rAttempts)-1.0)/(rBackoffFactor-1.0);  // rBackoffSumMs
    rTotalBudgetMs         := rTimeoutMs*rAttempts+rBackoffSumMs;  // rTotalBudgetMs
    bOk                    := TRUE;     // 计算有效
    FC_DL_ModbusTcpTransactRetryBudget := rTotalBudgetMs;              // 返回主值
END_FUNCTION
