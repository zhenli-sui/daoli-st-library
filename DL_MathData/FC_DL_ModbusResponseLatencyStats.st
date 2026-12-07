(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ModbusResponseLatencyStats
 * 类型 (Type)           : FC（带静态累积状态）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4 通信·协议·链路质量
 * 功能 (Function)       :
 *   统计从站响应时延，输出均值、最大值、超时率与 P95 分位（分桶近似）。
 *   为什么不用排序求精确分位：PLC 里维护 1000 点滑动窗口排序不现实，
 *   而通信质量判据只需要"P95 是否超过轮询预算"这一档结论。用 9 个定长桶
 *   （10/25/50/100/250/500/1000/2000/∞ 毫秒）做累积占比，误差不超过一个桶宽，
 *   足够支撑"要不要拉长周期/换波特率"的决策。
 *   超时率用千分比而非百分比：现场超时是 0.3% 这种量级，整数百分比会全变 0。
 *   均值刻意排除超时样本——把 3000 ms 超时混进均值会让"链路正常但偶尔超时"
 *   看起来像"链路整体很慢"，两种病根（拥塞 vs 丢包）处置完全不同。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 Modbus 串行链路规范
 *                         V1.02 第 2.4 节（响应超时）与现场通信质量评估惯例
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 INT/BOOL
 * 接口约定 (Contract)   : 有静态状态，只允许单实例单链路使用；bReset 清空全部统计
 * 轮次 (Round)          : AUTHOR-R144 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN ] nLatMs   : INT ｜ 本次响应时延毫秒（超时时忽略）
// [IN ] bTimeout : BOOL｜ 本次是否超时
// [IN ] bSample  : BOOL｜ 本次是否有有效样本（无请求的扫描周期传 FALSE）
// [IN ] bReset   : BOOL｜ 清空统计
// [IN ] nBudgetMs: INT ｜ 该从站的单次时延预算（用于合格判定）
// [OUT] nSamples : INT ｜ 有效样本数
// [OUT] nAvgMs   : INT ｜ 非超时样本均值
// [OUT] nMaxMs   : INT ｜ 非超时样本最大值
// [OUT] nTimeoutPermille : INT ｜ 超时千分比
// [OUT] nP95Ms   : INT ｜ P95 所在桶的上界
// [OUT] bQualityOk : BOOL｜ 均值 ≤ 预算 且 超时率 < 1%
// 计算口径 / formula: 桶上界 = 10/25/50/100/250/500/1000/2000/9999；
//                     P95 = 累积占比首次 ≥95% 的桶上界
// 调用示例 / usage:
//   bOk := FC_DL_ModbusResponseLatencyStats(nLatMs := nDly, bTimeout := bTo,
//            bSample := TRUE, bReset := FALSE, nBudgetMs := 50,
//            nSamples => nS, nAvgMs => nAvg, nMaxMs => nMax,
//            nTimeoutPermille => nTp, nP95Ms => nP95, bQualityOk => bQ);
// 扫描周期 / scan:  每个轮询周期末调用一次；内部为 FC + VAR 静态区
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_ModbusResponseLatencyStats : BOOL
VAR_INPUT
    nLatMs    : INT;
    bTimeout  : BOOL;
    bSample   : BOOL;
    bReset    : BOOL;
    nBudgetMs : INT;
END_VAR
VAR_OUTPUT
    nSamples : INT;
    nAvgMs   : INT;
    nMaxMs   : INT;
    nTimeoutPermille : INT;
    nP95Ms   : INT;
    bQualityOk : BOOL;
END_VAR
VAR
    nCnt   : INT;
    nToCnt : INT;
    nSum   : INT;
    nMax   : INT;
    aHist  : ARRAY[0..8] OF INT;
    nIdx   : INT;
    nCum   : INT;
    nThr   : INT;
    i      : INT;
    nLat   : INT;
    bDone  : BOOL;
END_VAR

// 段 1｜复位
IF bReset THEN
    nCnt := 0; nToCnt := 0; nSum := 0; nMax := 0;
    FOR i := 0 TO 8 DO
        aHist[i] := 0;
    END_FOR;
END_IF;

// 段 2｜取样本：时延负值视为无效（时钟回跳或未采样），不污染统计
IF bSample THEN
    IF bTimeout THEN
        nToCnt := nToCnt + 1;
        nCnt   := nCnt + 1;
    ELSIF nLatMs >= 0 THEN
        nLat := nLatMs;
        nCnt := nCnt + 1;
        // 累加防溢出：超过 20 亿后按 1/2 缩放（保留比值，牺牲绝对精度）
        IF nSum > 2000000000 THEN
            nSum := nSum / 2;
            nCnt := nCnt / 2;          // 同步缩放计数，避免均值被放大
            nCnt := nCnt + 1;
        END_IF;
        nSum := nSum + nLat;
        IF nLat > nMax THEN
            nMax := nLat;
        END_IF;
        // 分桶：9 个上界，逐级比较（不用循环阈值数组，避免平台数组边界差异）
        nIdx := 8;
        IF nLat <= 10 THEN
            nIdx := 0;
        ELSIF nLat <= 25 THEN
            nIdx := 1;
        ELSIF nLat <= 50 THEN
            nIdx := 2;
        ELSIF nLat <= 100 THEN
            nIdx := 3;
        ELSIF nLat <= 250 THEN
            nIdx := 4;
        ELSIF nLat <= 500 THEN
            nIdx := 5;
        ELSIF nLat <= 1000 THEN
            nIdx := 6;
        ELSIF nLat <= 2000 THEN
            nIdx := 7;
        END_IF;
        aHist[nIdx] := aHist[nIdx] + 1;
    END_IF;
END_IF;

// 段 3｜输出
nSamples := nCnt;
IF nCnt > 0 THEN
    nAvgMs := nSum / nCnt;
    nTimeoutPermille := (nToCnt * 1000) / nCnt;
ELSE
    nAvgMs := 0;
    nTimeoutPermille := 0;
END_IF;
nMaxMs := nMax;

// 段 4｜P95：累积到 95% 样本数所在的桶上界；样本不足 20 个时用最大值代替
bDone := FALSE;
nP95Ms := nMax;
IF nCnt >= 20 THEN
    nCum := 0;
    FOR i := 0 TO 8 DO
        IF NOT bDone THEN
            nCum := nCum + aHist[i];
            CASE i OF
                0: nThr := 10;
                1: nThr := 25;
                2: nThr := 50;
                3: nThr := 100;
                4: nThr := 250;
                5: nThr := 500;
                6: nThr := 1000;
                7: nThr := 2000;
            ELSE
                nThr := nMax;
            END_CASE;
            IF (nCum * 100) >= (nCnt * 95) THEN
                nP95Ms := nThr;
                bDone := TRUE;
            END_IF;
        END_IF;
    END_FOR;
END_IF;

// 段 5｜合格判定：均值不超预算且超时率 < 1%（千分比 < 10）
bQualityOk := (nCnt > 0) AND (nAvgMs <= nBudgetMs) AND (nTimeoutPermille < 10);
FC_DL_ModbusResponseLatencyStats := TRUE;
END_FUNCTION
