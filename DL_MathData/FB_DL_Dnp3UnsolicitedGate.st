(*==============================================================================
 * 组件名称 (Component)  : FB_DL_Dnp3UnsolicitedGate
 * 类型 (Type)           : FB（有状态）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4 通信·协议·数据格式·DNP3 帧层
 * 功能 (Function)       :
 *   DNP3 非请求响应（Unsolicited Response）门控：控制设备在什么时机允许主动上报。
 *   报文洪泛的成因几乎都在这里——事件多时设备会连发 UNS，主站来不及确认就堆积，
 *   链路进入"重传—拥塞—更多重传"的循环。规范给出的解药是静默期（quiet time）
 *   与突发上限，两者必须同时生效，只做静默期会在静默结束瞬间再爆一次。
 *   本件还带退避：连续达到突发上限就按倍数拉长等待，直到对端确认消化完。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 IEEE 1815-2012 第 4.4 节（非请求响应的静默期与重试）、第 4.4.2 节
 *                         （事件缓冲与洪泛抑制）、附录 B（通信参数推荐值）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；纯 IEC，无物理地址
 * 接口约定 (Contract)   : 时基由上层以毫秒实数传入，不绑定 RTC；静默期典型 5000 ms，突发上限 10 次
 * 轮次 (Round)          : AUTHOR-R139 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)

// 参数说明 / Parameter reference
//   bUnsReady   上游已组好一条 UNS（有事件且已开放上报）
//   bSentDone   本条已发出并被确认（上升沿）
//   rNowMs      当前毫秒时基
//   rQuietMs    静默期 [ms]；nMaxBurst 窗口内最多突发次数
//   rBackoffMs  退避基数 [ms]；bEnable 总开关
//   bReset      清突发计数与计时
// 计算口径 / formula:
//   bTrigger = bEnable AND bUnsReady AND (距上次发送 >= rQuietMs) AND (nBurst < nMaxBurst)
//   bSentDone 后 nBurst+1、重置计时；nBurst 达上限则等 rBackoffMs×(超限次数) 再放行
// 调用示例 / usage:
//   fbG(bUnsReady := bHasEvent, bSentDone := bAckDone, rNowMs := rMs,
//       rQuietMs := 5000.0, nMaxBurst := 10, rBackoffMs := 30000.0,
//       bEnable := TRUE, bReset := FALSE, bTrigger => bTx, nBurst => nCnt,
//       bBackoff => bBo, rWaitMs => rWait);
// 扫描周期 / 100 ms
// 运行环境 / env: IEC 61131-3 标准 ST；零 GVL、零物理地址
// 测试状态 / test: 待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_Dnp3UnsolicitedGate
VAR_INPUT
    bUnsReady  : BOOL;
    bSentDone  : BOOL;
    rNowMs     : REAL;
    rQuietMs   : REAL;
    nMaxBurst  : INT;
    rBackoffMs : REAL;
    bEnable    : BOOL;
    bReset     : BOOL;
END_VAR
VAR_OUTPUT
    bTrigger : BOOL;   // 允许发一条 UNS
    nBurst   : INT;    // 当前窗口已发次数
    bBackoff : BOOL;   // 处于退避
    rWaitMs  : REAL;   // 距下次可发的剩余等待
    nSuppressed : DINT;// 因门控被压下的条数
END_VAR
VAR
    bPrevDone : BOOL;
    rLastMs   : REAL;
    nOver     : INT;    // 连续超限轮次（退避倍数）
    rNeedMs   : REAL;
    bInit     : BOOL;
END_VAR

IF bReset OR (NOT bInit) THEN
    nBurst := 0;
    rLastMs := rNowMs;
    nOver := 0;
    nSuppressed := 0;
    bInit := TRUE;
    bPrevDone := FALSE;
END_IF;

bTrigger := FALSE;
bBackoff := FALSE;

// 段 1｜窗口计数：每发一条累加，静默期满一轮后清零
IF bSentDone AND (NOT bPrevDone) THEN
    nBurst := nBurst + 1;
    rLastMs := rNowMs;
    IF (nMaxBurst > 0) AND (nBurst >= nMaxBurst) THEN
        nOver := nOver + 1;
    END_IF;
END_IF;
bPrevDone := bSentDone;

// 段 2｜静默期满即开新窗口（计数值归零，但退避倍数保留到真正消化）
IF (rNowMs - rLastMs) >= rQuietMs THEN
    IF nOver > 0 THEN
        // 还在退避：需等到 rBackoffMs×nOver 之后
        rNeedMs := rBackoffMs * INT_TO_REAL(nOver);
        IF (rNowMs - rLastMs) >= rNeedMs THEN
            nOver := 0;
            nBurst := 0;
        ELSE
            bBackoff := TRUE;
            rWaitMs := rNeedMs - (rNowMs - rLastMs);
        END_IF;
    ELSE
        nBurst := 0;
    END_IF;
ELSE
    rWaitMs := rQuietMs - (rNowMs - rLastMs);
END_IF;

// 段 3｜放行判定：三个条件同时成立才发
IF bEnable AND bUnsReady AND (NOT bBackoff) THEN
    IF (rNowMs - rLastMs) >= rQuietMs THEN
        IF (nMaxBurst <= 0) OR (nBurst < nMaxBurst) THEN
            bTrigger := TRUE;
        ELSE
            nSuppressed := nSuppressed + 1;
        END_IF;
    ELSE
        nSuppressed := nSuppressed + 1;
    END_IF;
END_IF;
END_FUNCTION_BLOCK
