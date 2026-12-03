(*==============================================================================
 * 组件名称 (Component)  : FB_DL_MaintIntervalAdaptive
 * 类型 (Type)           : FB（按工况严酷度自适应缩短维护间隔）
 * 目录 (Category)       : DL_Device
 * 功能 (Function)       : 同一台泵，连续满负荷带颗粒介质与间歇轻载，轴承寿命差数倍。
 *                         本件按严酷度指数（0~1，可由负荷率、启停频次、介质磨蚀等
 *                         加权得到）对基准维护间隔做有上限的缩短，并把结果钳在最小
 *                         间隔之上，避免「越算越短」导致过度维护。
 *                         现场价值：一刀切的固定间隔要么过度换件、要么漏保；给出
 *                         可审计的缩短系数，比依赖老师傅经验可复现。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 IEC 60300-3-11（以可靠性为中心
 *                         的维护：按运行条件调整间隔）与 ISO 14224 工况分级思想
 *                         独立实现；未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500 直接可用；纯代数。
 * 接口约定 (Contract)   : rMaxShortenPct 上限 50%，防止严酷度误标把间隔砍到不可执行；
 *                         结果不小于 rMinHours；bClamped 标明是否被下限钳住。
 * 轮次 (Round)          : AUTHOR-R125 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] bEn            : BOOL ｜ 使能
// [IN   ] rBaseHours     : REAL ｜ 基准维护间隔（小时）
// [IN   ] rSeverity      : REAL ｜ 严酷度指数 0..1（0 = 温和，1 = 极端）
// [IN   ] rMaxShortenPct : REAL ｜ 最大缩短百分比（0..50）
// [IN   ] rMinHours      : REAL ｜ 允许的最小间隔（小时）
// [OUT  ] rIntervalHours : REAL ｜ 调整后的间隔
// [OUT  ] rShortenPct    : REAL ｜ 实际缩短百分比
// [OUT  ] nBand          : INT ｜ 严酷度分档 0 温和 / 1 一般 / 2 严酷 / 3 极端
// [OUT  ] bClamped       : BOOL ｜ 结果被最小间隔钳住
// [OUT  ] bBadParam      : BOOL ｜ 基准间隔或最小间隔非法
// 计算口径 / formula: interval = base × (1 − shorten/100)；shorten = clamp(sev,0,1) × maxShorten
// 调用示例 / usage: fbIv(bEn := TRUE, rBaseHours := 4000.0, rSeverity := rSevIdx,
//   rMaxShortenPct := 30.0, rMinHours := 1000.0);
//   rDue := fbIv.rIntervalHours;  nBand 用于 HMI 分档着色
// 扫描周期 / scan:    配置变更时或每 10 s 计算一次即可（无状态积分）
// 运行环境 / env:   IEC 61131-3 标准 ST；CODESYS / TwinCAT / 汇川 / S7-1500 移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本件仅通过静态编译闸，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_MaintIntervalAdaptive
VAR_INPUT
    bEn            : BOOL;
    rBaseHours     : REAL;
    rSeverity      : REAL;
    rMaxShortenPct : REAL;
    rMinHours      : REAL;
END_VAR
VAR_OUTPUT
    rIntervalHours : REAL;
    rShortenPct    : REAL;
    nBand          : INT;
    bClamped       : BOOL;
    bBadParam      : BOOL;
END_VAR
VAR
    rSev  : REAL;
    rMax  : REAL;
END_VAR

rIntervalHours := 0.0;
rShortenPct := 0.0;
nBand := 0;
bClamped := FALSE;
bBadParam := FALSE;

IF NOT bEn THEN
    RETURN;
END_IF;

IF (rBaseHours <= 0.0) OR (rMinHours <= 0.0) OR (rMinHours > rBaseHours) THEN
    bBadParam := TRUE;
    rIntervalHours := rBaseHours;
    RETURN;
END_IF;

rSev := rSeverity;
IF rSev < 0.0 THEN
    rSev := 0.0;
END_IF;
IF rSev > 1.0 THEN
    rSev := 1.0;
END_IF;

rMax := rMaxShortenPct;
IF rMax < 0.0 THEN
    rMax := 0.0;
END_IF;
IF rMax > 50.0 THEN
    rMax := 50.0;                              (* 超过 50% 的缩短不可执行，硬性封顶 *)
END_IF;

(* 严酷度分档：用于 HMI 展示与人工复核 *)
IF rSev >= 0.80 THEN
    nBand := 3;
ELSIF rSev >= 0.50 THEN
    nBand := 2;
ELSIF rSev >= 0.25 THEN
    nBand := 1;
ELSE
    nBand := 0;
END_IF;

rShortenPct := rSev * rMax;
rIntervalHours := rBaseHours * (1.0 - rShortenPct / 100.0);

IF rIntervalHours < rMinHours THEN
    rIntervalHours := rMinHours;
    bClamped := TRUE;
    (* 回写真实缩短比例，避免 HMI 显示与实际间隔不一致 *)
    rShortenPct := (1.0 - rMinHours / rBaseHours) * 100.0;
END_IF;

END_FUNCTION_BLOCK
