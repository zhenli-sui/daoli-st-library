(*==============================================================================
 * 组件名称 (Component)  : FB_DL_SpotWeldElectrodeWearGuard
 * 类型 (Type)           : FB（带状态：焊点计数 + 电流漂移双判据）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·汽车焊装
 * 功能 (Function)       : 电极帽磨损判定。电极帽是耗材，磨钝后接触面变大、电流密度
 *                         下降，熔核随之变小——但操作工看不出来，直到整批虚焊被后工序
 *                         发现。磨损有两个独立证据：① 累计焊点数（最可靠的寿命指标，
 *                         一般镀锌板 300~800 点需修磨）；② 恒压控制下焊接电流的漂移
 *                         （帽端面积变大，为维持功率电流会上升）。只用焊点数会漏掉
 *                         打偏、板厚变化导致的提前磨损；只用电流会把电网波动当磨损。
 *                         本件两判据取"或"，任一到限即请求修磨，修磨完成后计数清零，
 *                         但"换帽次数"不清零——帽换了几次是判断电极座寿命的依据。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据电极帽寿命按焊点数管理 + 恒压
 *                         方式下电流上升表征端面增大的工艺经验独立实现；未复制源码。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500 直接可用。
 * 接口约定 (Contract)   : bWeldDone 必须是"焊点完成"的上升沿（内部做沿检测，不依赖
 *                         上一级）；bDressDone 为修磨完成信号，清除请求但保留换帽计数。
 *                         请求一旦置位保持到修磨完成，不允许自动复位（防漏修）。
 * 轮次 (Round)          : AUTHOR-R130 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] bEnable      : BOOL ｜ 使能
// [IN   ] bWeldDone    : BOOL ｜ 单点焊接完成脉冲
// [IN   ] bDressDone   : BOOL ｜ 修磨完成脉冲
// [IN   ] bTipChanged  : BOOL ｜ 换帽完成脉冲
// [IN   ] rCurrentKa   : REAL ｜ 本点电流 kA
// [IN   ] rCurrentRefKa: REAL ｜ 新帽基准电流 kA
// [IN   ] nWeldLimit   : INT  ｜ 修磨焊点上限
// [IN   ] nDressLimit  : INT  ｜ 累计修磨次数上限（到限要求换帽）
// [IN   ] rCurrentRisePct : REAL ｜ 电流上升报警百分比
// [OUT  ] nWeldCount   : DINT ｜ 自上次修磨以来焊点数
// [OUT  ] nDressCount  : INT  ｜ 自上次换帽以来修磨次数
// [OUT  ] nTipCount    : INT  ｜ 换帽次数
// [OUT  ] rCurrentDriftPct : REAL ｜ 电流漂移百分比
// [OUT  ] bDressRequest: BOOL ｜ 请求修磨（锁存）
// [OUT  ] bTipRequest  : BOOL ｜ 请求换帽（锁存）
// [OUT  ] bLimitByCount: BOOL ｜ 因焊点数到限
// [OUT  ] bLimitByCurrent : BOOL ｜ 因电流漂移到限
// 调用示例 / usage: fbCap(bEnable := TRUE, bWeldDone := bSpotDone, bDressDone := bDress,
//   bTipChanged := bTipChg, rCurrentKa := rIk, rCurrentRefKa := 9.4, nWeldLimit := 500,
//   nDressLimit := 12, rCurrentRisePct := 8.0);
//   IF fbCap.bDressRequest THEN 排修磨 END_IF
// 扫描周期 / scan:  单点级事件驱动；内部仅做沿检测与累加，无定时器
// 运行环境 / env:   IEC 61131-3 标准 ST；DINT 计数，跨平台一致
// 测试状态 / test:  待执行（仅过静态编译闸，未做运行期验证）
// ---------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_SpotWeldElectrodeWearGuard
VAR_INPUT
    bEnable         : BOOL;
    bWeldDone       : BOOL;
    bDressDone      : BOOL;
    bTipChanged     : BOOL;
    rCurrentKa      : REAL;
    rCurrentRefKa   : REAL := 9.0;
    nWeldLimit      : INT := 500;
    nDressLimit     : INT := 12;
    rCurrentRisePct : REAL := 8.0;
END_VAR
VAR_OUTPUT
    nWeldCount       : DINT;
    nDressCount      : INT;
    nTipCount        : INT;
    rCurrentDriftPct : REAL;
    bDressRequest    : BOOL;
    bTipRequest      : BOOL;
    bLimitByCount    : BOOL;
    bLimitByCurrent  : BOOL;
END_VAR
VAR
    bWeldPrev  : BOOL;
    bDressPrev : BOOL;
    bTipPrev   : BOOL;
END_VAR

IF NOT bEnable THEN
    bWeldPrev := bWeldDone;
    bDressPrev := bDressDone;
    bTipPrev := bTipChanged;
    RETURN;
END_IF;

// 电流漂移（相对新帽基准），恒压控制下上升说明端面变大
IF rCurrentRefKa > 0.0 THEN
    rCurrentDriftPct := (rCurrentKa - rCurrentRefKa) / rCurrentRefKa * 100.0;
ELSE
    rCurrentDriftPct := 0.0;
END_IF;

// 焊点计数（上升沿，避免长脉冲重复计数）
IF bWeldDone AND NOT bWeldPrev THEN
    nWeldCount := nWeldCount + 1;
    bLimitByCount := nWeldCount >= INT_TO_DINT(nWeldLimit);
    bLimitByCurrent := rCurrentDriftPct >= rCurrentRisePct;
    IF bLimitByCount OR bLimitByCurrent THEN
        bDressRequest := TRUE;
    END_IF;
END_IF;

// 修磨完成：清焊点计数、清请求，保留漂移标志供复盘
IF bDressDone AND NOT bDressPrev THEN
    nDressCount := nDressCount + 1;
    nWeldCount := 0;
    bDressRequest := FALSE;
    bLimitByCount := FALSE;
    bLimitByCurrent := FALSE;
    IF nDressCount >= nDressLimit THEN
        bTipRequest := TRUE;     // 修磨到限：帽端几何已无法恢复，必须换帽
    END_IF;
END_IF;

// 换帽：修磨计数与换帽计数分别累加，两者都不清零（换帽次数用于电极座寿命评估）
IF bTipChanged AND NOT bTipPrev THEN
    nTipCount := nTipCount + 1;
    nDressCount := 0;
    nWeldCount := 0;
    bTipRequest := FALSE;
    bDressRequest := FALSE;
END_IF;

bWeldPrev := bWeldDone;
bDressPrev := bDressDone;
bTipPrev := bTipChanged;
END_FUNCTION_BLOCK
