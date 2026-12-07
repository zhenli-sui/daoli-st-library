(*==============================================================================
 * 组件名称 (Component)  : FC_DL_FaultDormancyScore
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_Device ｜ 桶 B5 报警·诊断·维护（间歇故障量化）
 * 功能 (Function)       :
 *   间歇故障「潜伏度」评分：把「出现次数 / 活跃占空比 / 复现间隔 / 距上次出现时长」
 *   归一加权成 0~100 的分数，用来回答维修班最烦的那个问题——
 *   「这个报警一闪就没了，到底要不要现在停线去查？」
 *   潜伏度高 = 出现频繁但占用时间极短：这类故障越拖越容易在满负荷时变成硬故障；
 *   潜伏度低 = 要么偶发一次、要么一直挂着（后者不需要评分，它本来就看得见）。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 ISO 13374-1 状态监测与诊断数据处理
 *                         （异常检测到健康评估的分层）、IEC 60812 FMEA（间歇失效的
 *                         危害与检出性）、SEMI E10 运行可靠性指标（间歇停机占比）；
 *                         权重模型为本件自定工程口径，非标准强制公式
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；纯 REAL 运算
 * 接口约定 (Contract)   : 统计窗口与间隔单位统一为「小时」；占空比为 0~100 的百分数；
 *                         输出分数 0~100，>=60 建议本班排查，>=80 建议立即停线检查；
 *                         输入全是统计量，本件不采集、不计时，由统计块（如 SOE 计数）喂
 * 轮次 (Round)          : AUTHOR-R155 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// 计算口径 / formula（四因子加权，权重合计 1.00）:
//   f_occ = min(1, 出现次数 / 20)           频度（20 次视为高频）      权重 0.35
//   f_duty= 1 - min(1, 占空比 / 20)          短促度（越短越潜伏）        权重 0.25
//   f_gap = 1 - min(1, 中位间隔 / 窗口时长)  复现密集度                  权重 0.20
//   f_rec = 1 - min(1, 距上次出现 / 窗口)    新近度                      权重 0.20
//   score = 100 * Σ(权重 × 因子)
// 调用示例 / usage:
//   rScore := FC_DL_FaultDormancyScore(nOccur := 14, rWindowH := 168.0, rDutyPct := 0.8,
//               rMedianGapH := 9.5, rSinceLastH := 2.0, nLevel => nLv, bEscalate => bEsc);
// 扫描周期 / 60 s（统计型指标，分钟级刷新即可）
// 运行环境 / env: CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；IEC 61131-3 标准 ST
// 测试状态 / test: 待执行（仅过静态编译闸；权重需按现场数据回归后再定版）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_FaultDormancyScore : REAL
VAR_INPUT
    nOccur      : INT;    // 统计窗口内出现次数
    rWindowH    : REAL;   // 统计窗口 [h]
    rDutyPct    : REAL;   // 故障位活跃占空比 [%]（累计激活时长/窗口）
    rMedianGapH : REAL;   // 复现间隔中位数 [h]
    rSinceLastH : REAL;   // 距最后一次出现 [h]
END_VAR
VAR_OUTPUT
    nLevel    : INT;   // 0 观察 ｜ 1 本班排查（>=60） ｜ 2 立即停线（>=80）
    bEscalate : BOOL;  // TRUE = 达到升级阈值
END_VAR
VAR CONSTANT
    DL_OCCFULL : REAL := 20.0;   // 频度饱和点（次）
    DL_DUTYFULL: REAL := 20.0;   // 占空比饱和点（%），超过视为「常挂」不是潜伏
    DL_W1      : REAL := 0.35;
    DL_W2      : REAL := 0.25;
    DL_W3      : REAL := 0.20;
    DL_W4      : REAL := 0.20;
    DL_100     : REAL := 100.0;
    DL_L1      : REAL := 60.0;
    DL_L2      : REAL := 80.0;
    DL_EPS     : REAL := 0.0001;
END_VAR
VAR
    rF1, rF2, rF3, rF4 : REAL;
    rScore : REAL;
END_VAR

// 段 1｜预置
nLevel := 0;
bEscalate := FALSE;

IF rWindowH > DL_EPS THEN
    // 段 2｜频度因子：次数饱和
    rF1 := INT_TO_REAL(nOccur) / DL_OCCFULL;
    IF rF1 > 1.0 THEN
        rF1 := 1.0;
    ELSIF rF1 < 0.0 THEN
        rF1 := 0.0;
    END_IF;

    // 段 3｜短促因子：占空比越低越「潜伏」
    rF2 := 1.0 - (rDutyPct / DL_DUTYFULL);
    IF rF2 > 1.0 THEN
        rF2 := 1.0;
    ELSIF rF2 < 0.0 THEN
        rF2 := 0.0;
    END_IF;

    // 段 4｜复现密集度（间隔相对窗口）
    rF3 := 1.0 - (rMedianGapH / rWindowH);
    IF rF3 > 1.0 THEN
        rF3 := 1.0;
    ELSIF rF3 < 0.0 THEN
        rF3 := 0.0;
    END_IF;

    // 段 5｜新近度（越近越需要在本次检修窗口内处理）
    rF4 := 1.0 - (rSinceLastH / rWindowH);
    IF rF4 > 1.0 THEN
        rF4 := 1.0;
    ELSIF rF4 < 0.0 THEN
        rF4 := 0.0;
    END_IF;

    // 段 6｜加权求和与分级
    rScore := DL_100 * (DL_W1 * rF1 + DL_W2 * rF2 + DL_W3 * rF3 + DL_W4 * rF4);
    IF rScore >= DL_L2 THEN
        nLevel := 2;
        bEscalate := TRUE;
    ELSIF rScore >= DL_L1 THEN
        nLevel := 1;
        bEscalate := TRUE;
    END_IF;
    FC_DL_FaultDormancyScore := rScore;
ELSE
    FC_DL_FaultDormancyScore := 0.0;
END_IF;
END_FUNCTION
