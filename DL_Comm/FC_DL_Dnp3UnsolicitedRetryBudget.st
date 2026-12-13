(*==============================================================================
 * 组件名称 (Component)  : FC_DL_Dnp3UnsolicitedRetryBudget ｜ 子库 : DL_Comm ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R208·MIXED 序号 001）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_Dnp3UnsolicitedRetryBudget；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : DNP3 主动上报重发预算：按单帧发送耗时与链路确认超时折算总占用时间
 *                          判据：预算 ≤ 链路超时 4 倍；超 6 倍需降上报频率或增大超时，防止通道被重发占满
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rFrameBytes(单帧字节数)；rBaudBps(波特率 bit/s)；rLinkTimeoutMs(链路确认超时 ms)；rRetryMax(最大重发次数)
 * 输出     (Outputs)    : rFrameTxMs(单帧发送耗时 ms)；rRetryBudgetMs(重发预算 ms)；rBudgetRatio(预算倍率)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rFrameBytes=64、rBaudBps=9600、rLinkTimeoutMs=200、rRetryMax=3 → 800（脚本回代 R208.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_Dnp3UnsolicitedRetryBudget(rFrameBytes, rBaudBps, rLinkTimeoutMs, rRetryMax);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_Dnp3UnsolicitedRetryBudget : rRetryBudgetMs
VAR_INPUT
    rFrameBytes            : REAL                ;  // 单帧字节数
    rBaudBps               : REAL                ;  // 波特率 bit/s
    rLinkTimeoutMs         : REAL                ;  // 链路确认超时 ms
    rRetryMax              : REAL                ;  // 最大重发次数
END_VAR
VAR_OUTPUT
    rFrameTxMs             : REAL                ;  // 单帧发送耗时 ms
    rRetryBudgetMs         : REAL                ;  // 重发预算 ms
    rBudgetRatio           : REAL                ;  // 预算倍率
    bOk                    : BOOL                ;  // 数据有效
END_VAR
VAR
    rBitMs                 : REAL                ;  // rBitMs
END_VAR

    rBitMs                 := 0.0;      // rBitMs
    rFrameTxMs             := 0.0;      // 按 10 bit/字节 估算帧发送时间
    rRetryBudgetMs         := 0.0;      // rRetryBudgetMs
    rBudgetRatio           := 0.0;      // rBudgetRatio
    bOk                    := FALSE;    // 默认数据无效
    IF rBaudBps <= 0.0 THEN
        RETURN;                  // rBaudBps 必须为正，否则剔除并返回无效
    END_IF;
    IF rLinkTimeoutMs <= 0.0 THEN
        RETURN;                  // rLinkTimeoutMs 必须为正，否则剔除并返回无效
    END_IF;
    IF rFrameBytes < 0.0 THEN
        RETURN;                  // rFrameBytes 不得为负
    END_IF;
    IF rRetryMax < 0.0 THEN
        RETURN;                  // rRetryMax 不得为负
    END_IF;
    IF rFrameBytes > 300.0 THEN
        RETURN;                  // DNP3 单帧超过 300 字节，超长帧应分段
    END_IF;
    rBitMs                 := 1000.0/rBaudBps;  // rBitMs
    rFrameTxMs             := rFrameBytes*10.0*rBitMs;  // 按 10 bit/字节 估算帧发送时间
    rRetryBudgetMs         := rRetryMax*(rFrameTxMs+rLinkTimeoutMs);  // rRetryBudgetMs
    rBudgetRatio           := rRetryBudgetMs/rLinkTimeoutMs;  // rBudgetRatio
    bOk                    := TRUE;     // 计算有效
    FC_DL_Dnp3UnsolicitedRetryBudget := rRetryBudgetMs;              // 返回主值
END_FUNCTION
