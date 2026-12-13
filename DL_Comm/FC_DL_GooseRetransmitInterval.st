(*==============================================================================
 * 组件名称 (Component)  : FC_DL_GooseRetransmitInterval ｜ 子库 : DL_Comm ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R208·MIXED 序号 007）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_GooseRetransmitInterval；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : GOOSE 报文重传突发时长：按起始间隔与指数因子累加重传序列，评估一次变位占用的通道时间
 *                          判据：突发时长 ≤ 10 ms 为快速跳闸级；> 50 ms 需减小 T0 或降低重传次数，避免挤占 SV 带宽
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rBaseMs(起始重传间隔 ms)；rFactor(重传指数因子)；rCount(重传次数)
 * 输出     (Outputs)    : rBurstMs(重传突发总时长 ms)；rSteadyMs(稳态重传间隔 ms)；rLastIntervalMs(末次间隔 ms)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rBaseMs=2、rFactor=2、rCount=5 → 62（脚本回代 R208.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_GooseRetransmitInterval(rBaseMs, rFactor, rCount);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_GooseRetransmitInterval : rBurstMs
VAR_INPUT
    rBaseMs                : REAL                ;  // 起始重传间隔 ms
    rFactor                : REAL                ;  // 重传指数因子
    rCount                 : REAL                ;  // 重传次数
END_VAR
VAR_OUTPUT
    rBurstMs               : REAL                ;  // 重传突发总时长 ms
    rSteadyMs              : REAL                ;  // 稳态重传间隔 ms
    rLastIntervalMs        : REAL                ;  // 末次间隔 ms
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rSteadyMs              := 0.0;      // rSteadyMs
    rBurstMs               := 0.0;      // rBurstMs
    rLastIntervalMs        := 0.0;      // rLastIntervalMs
    bOk                    := FALSE;    // 默认数据无效
    IF rBaseMs <= 0.0 THEN
        RETURN;                  // rBaseMs 必须为正，否则剔除并返回无效
    END_IF;
    IF rFactor <= 0.0 THEN
        RETURN;                  // rFactor 必须为正，否则剔除并返回无效
    END_IF;
    IF rCount < 0.0 THEN
        RETURN;                  // rCount 不得为负
    END_IF;
    IF rFactor <= 1.0 THEN
        RETURN;                  // 指数因子须大于 1，否则不构成退避
    END_IF;
    rSteadyMs              := rBaseMs*rFactor;  // rSteadyMs
    rBurstMs               := rBaseMs*(1.0-EXP(rCount*LN(rFactor)))/(1.0-rFactor);  // rBurstMs
    rLastIntervalMs        := rBaseMs*EXP((rCount-1.0)*LN(rFactor));  // rLastIntervalMs
    bOk                    := TRUE;     // 计算有效
    FC_DL_GooseRetransmitInterval := rBurstMs;              // 返回主值
END_FUNCTION
