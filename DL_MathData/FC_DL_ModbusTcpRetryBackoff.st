(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ModbusTcpRetryBackoff
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4 通信·协议·数据格式·Modbus-TCP
 * 功能 (Function)       :
 *   事务失败后的重试退避计算：指数退避 + 确定性抖动 + 放弃门限。
 *   ① 指数退避不是"乘 2 就完事"：必须封顶，否则第 10 次失败后等待 17 分钟，
 *      恢复时间被自己拖长；工程上封顶取 30 s（可配）；
 *   ② 抖动不能用随机数（PLC 无合适熵源，且不利于复现现场问题），
 *      用事务号做确定性抖动，让同一台设备的重试时刻稳定可预测；
 *   ③ 连续失败到门限应停止重试并上报"链路不可用"，继续重试只会把
 *      有限的连接槽位占满，把可恢复的偶发故障放大成整段离线。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 Modbus Messaging on TCP/IP
 *                         Implementation Guide V1.0b 第 4.4 节（重连与重试策略）；
 *                         指数退避与抖动思想见 RFC 6298 第 5 节（RTO 计算）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；纯整数
 * 接口约定 (Contract)   : nFailCount 为连续失败次数（成功即由上层清零）
 * 轮次 (Round)          : AUTHOR-R140 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN ] nFailCount : INT  ｜ 连续失败次数 0..99（0 表示未失败，直接返回基础间隔）
// [IN ] nBaseMs    : DINT ｜ 首次重试间隔（建议 200~500）
// [IN ] nMaxMs     : DINT ｜ 封顶间隔（建议 30000）
// [IN ] nTidSeed   : DINT ｜ 抖动种子，取当前事务号 0..65535
// [OUT] nBackoffMs : DINT ｜ 退避间隔（未含抖动）
// [OUT] nJitterMs  : DINT ｜ 抖动 0..199 ms
// [OUT] nWaitMs    : DINT ｜ 实际等待 = 退避 + 抖动
// [OUT] bGiveUp    : BOOL ｜ 已达放弃门限（建议 6 次）
// [OUT] bBad       : BOOL ｜ 入参越界
// [RET] 可用       : BOOL（非 bBad）
// 计算口径 / formula: backoff = min(base*2^(n-1), max)；jitter = (seed*37) MOD 200
// 调用示例 / usage:
//   bOk := FC_DL_ModbusTcpRetryBackoff(nFailCount := 3, nBaseMs := 300, nMaxMs := 30000,
//            nTidSeed := 1201, nBackoffMs => nBo, nJitterMs => nJi,
//            nWaitMs => nW, bGiveUp => bG, bBad => bB);
// 扫描周期 / scan:  每次事务失败后调用一次
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_ModbusTcpRetryBackoff : BOOL
VAR_INPUT
    nFailCount : INT;    // 连续失败次数 / Consecutive failures
    nBaseMs    : DINT;   // 基础间隔 / Base interval
    nMaxMs     : DINT;   // 封顶间隔 / Max interval
    nTidSeed   : DINT;   // 抖动种子 / Jitter seed
END_VAR
VAR_OUTPUT
    nBackoffMs : DINT;   // 退避 / Backoff
    nJitterMs  : DINT;   // 抖动 / Jitter
    nWaitMs    : DINT;   // 等待 / Wait
    bGiveUp    : BOOL;   // 放弃重试 / Give up
    bBad       : BOOL;   // 入参非法 / Bad input
END_VAR
VAR
    nShift : INT;        // 已翻倍次数 / Doublings applied
    nAcc   : DINT;       // 累加值 / Accumulator
END_VAR
VAR CONSTANT
    DL_FAIL_MAX : INT := 99;     // 失败计数上限
    DL_GIVEUP   : INT := 6;      // 放弃门限
    DL_JITTER_MOD : DINT := 200; // 抖动模
    DL_JITTER_MUL : DINT := 37;  // 抖动乘子（质数，避免与周期共振）
END_VAR

FC_DL_ModbusTcpRetryBackoff := FALSE;
nBackoffMs := 0; nJitterMs := 0; nWaitMs := 0; bGiveUp := FALSE; bBad := FALSE;

// 段 1｜入参校验
IF (nFailCount < 0) OR (nFailCount > DL_FAIL_MAX) OR (nBaseMs <= 0) OR
   (nMaxMs < nBaseMs) OR (nTidSeed < 0) THEN
    bBad := TRUE;
    RETURN;
END_IF;

// 段 2｜指数退避，逐次翻倍并封顶（用循环而非幂运算，避免溢出）
nBackoffMs := nBaseMs;
IF nFailCount > 1 THEN
    nShift := nFailCount - 1;
    IF nShift > 10 THEN
        nShift := 10;              // 2^10 已达 300 s 量级，再翻无意义
    END_IF;
    FOR nAcc := 1 TO nShift DO
        IF nBackoffMs < nMaxMs THEN
            nBackoffMs := nBackoffMs * 2;
            IF nBackoffMs > nMaxMs THEN
                nBackoffMs := nMaxMs;
            END_IF;
        END_IF;
    END_FOR;
END_IF;

// 段 3｜确定性抖动：同一事务号永远得到同一偏移，便于现场复现
nJitterMs := (nTidSeed * DL_JITTER_MUL) MOD DL_JITTER_MOD;

// 段 4｜实际等待与放弃门限
nWaitMs := nBackoffMs + nJitterMs;
bGiveUp := (nFailCount >= DL_GIVEUP);

FC_DL_ModbusTcpRetryBackoff := TRUE;
END_FUNCTION
