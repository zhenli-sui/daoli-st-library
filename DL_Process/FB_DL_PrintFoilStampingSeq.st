(*==============================================================================
 * 组件名称 (Component)  : FB_DL_PrintFoilStampingSeq
 * 类型 (Type)           : FB（烫金工序状态机）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·印刷（烫金）
 * 功能 (Function)       : 烫金一个循环的顺序控制：送箔→合压加热→保压→剥离→跳步。
 *                         保压时间不足会造成转移不全（字迹发花），过长则烫糊并浪费箔；
 *                         剥离必须等压印头完全抬起后才允许送箔，否则会拉断箔带。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据烫金工艺（温度 100~150 ℃、
 *                         保压 0.3~0.8 s、箔带步进）与"抬压后送箔"联锁惯例；独立实现。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；时间按扫描周期累加。
 * 接口约定 (Contract)   : 每扫描周期调用；rScanMs 为实际扫描周期 ms；bTopPos 为压印头到位信号。
 * 轮次 (Round)          : AUTHOR-R132 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] bStart      : BOOL ｜ 启动（上升沿触发一个循环）
// [IN   ] bStop       : BOOL ｜ 停止
// [IN   ] bTopPos     : BOOL ｜ 压印头在上位
// [IN   ] rTempC      : REAL ｜ 烫印温度 ℃
// [IN   ] rSpC        : REAL ｜ 设定温度 ℃
// [IN   ] rTolC       : REAL ｜ 温度容差 K
// [IN   ] rDwellNeedS : REAL ｜ 保压时间 s
// [IN   ] rScanMs     : REAL ｜ 扫描周期 ms
// [OUT  ] bFeedFoil   : BOOL ｜ 送箔
// [OUT  ] bPress      : BOOL ｜ 合压
// [OUT  ] bHeater     : BOOL ｜ 加热
// [OUT  ] nState      : INT  ｜ 0 空闲 10 送箔 20 合压 30 保压 40 剥离 50 完成 90 故障
// [OUT  ] rDwellS     : REAL ｜ 已保压 s
// [OUT  ] nCycle      : DINT ｜ 完成循环数
// [OUT  ] bFault      : BOOL ｜ 故障（温度未到/超时）
// [RET  ] 无
// 计算口径 / formula: 保压按 dt 累加；温度未入带不允许合压；剥离需 bTopPos 到位
// 调用示例 / usage:
//   fbFoil(bStart := TRUE, bStop := FALSE, bTopPos := TRUE, rTempC := 120.0,
//   rSpC := 120.0, rTolC := 5.0, rDwellNeedS := 0.5, rScanMs := 20.0);
// 扫描周期 / scan:  20 ms 周期；保压按 rScanMs 累加
// 运行环境 / env:   IEC 61131-3 标准 ST；CASE 带 ELSE 兜底；合压与送箔互锁
// 测试状态 / test:  待执行（仅过静态编译闸，未做运行期核对）
// ---------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_PrintFoilStampingSeq
VAR_INPUT
    bStart      : BOOL;    // 启动 / Start
    bStop       : BOOL;    // 停止 / Stop
    bTopPos     : BOOL;    // 压印头上位 / Head at top
    rTempC      : REAL;    // 实测温度 [C] / Measured temperature [C]
    rSpC        : REAL;    // 设定温度 [C] / Setpoint [C]
    rTolC       : REAL;    // 容差 [K] / Tolerance [K]
    rDwellNeedS : REAL;    // 保压需求 [s] / Required dwell [s]
    rScanMs     : REAL;    // 扫描周期 [ms] / Scan cycle [ms]
END_VAR
VAR_OUTPUT
    bFeedFoil   : BOOL;    // 送箔 / Feed foil
    bPress      : BOOL;    // 合压 / Press
    bHeater     : BOOL;    // 加热 / Heater
    nState      : INT;     // 状态 / State
    rDwellS     : REAL;    // 已保压 [s] / Elapsed dwell [s]
    nCycle      : DINT;    // 循环数 / Cycle count
    bFault      : BOOL;    // 故障 / Fault
END_VAR
VAR
    rDtS     : REAL;       // 周期时长 [s] / Cycle time [s]
    rStepS   : REAL;       // 当前步已耗时 [s] / Step elapsed [s]
    rLimitS  : REAL;       // 步超时上限 [s] / Step timeout [s]
    bInBand  : BOOL;       // 温度入带 / Temperature in band
    bStartOld: BOOL;       // 上周期启动 / Previous start
    bRising  : BOOL;       // 启动上升沿 / Start rising edge
END_VAR
VAR CONSTANT
    ST_IDLE  : INT := 0;   // 空闲 / Idle
    ST_FEED  : INT := 10;  // 送箔 / Feed foil
    ST_PRESS : INT := 20;  // 合压 / Press down
    ST_DWELL : INT := 30;  // 保压 / Dwell
    ST_PEEL  : INT := 40;  // 剥离 / Peel
    ST_DONE  : INT := 50;  // 完成 / Done
    ST_FAULT : INT := 90;  // 故障 / Fault
    DL_EPS   : REAL := 1.0E-9;   // 周期零闸 [-] / Cycle gate
    DL_BIG   : REAL := 1.0E12;   // 非有限值闸 [-] / Finiteness gate
    FEED_MIN_S : REAL := 0.15;   // 最短送箔时间 [s] / Minimum feed time [s]
    MOVE_MAX_S : REAL := 2.0;    // 动作超时 [s] / Motion timeout [s]
END_VAR

IF (rScanMs > DL_EPS) AND (rScanMs < DL_BIG) THEN
    rDtS := rScanMs / 1000.0;
ELSE
    rDtS := 0.02;
END_IF;

bRising := bStart AND NOT bStartOld;
bStartOld := bStart;

bFeedFoil := FALSE;
bPress := FALSE;
bHeater := FALSE;
bFault := FALSE;

bInBand := FALSE;
IF (rTempC > -DL_BIG) AND (rTempC < DL_BIG) THEN
    IF rTempC >= (rSpC - rTolC) AND rTempC <= (rSpC + rTolC) THEN
        bInBand := TRUE;
    END_IF;
END_IF;

IF bStop THEN
    nState := ST_IDLE;
    rDwellS := 0.0;
    rStepS := 0.0;
END_IF;

CASE nState OF
ST_IDLE:
    // 待机也保持加热，避免每次起烫都要等升温
    bHeater := TRUE;
    rDwellS := 0.0;
    rStepS := 0.0;
    IF bRising THEN
        IF NOT bInBand THEN
            // 温度未到就起烫，直接判故障，不允许"边升温边压印"
            nState := ST_FAULT;
        ELSE
            nState := ST_FEED;
        END_IF;
    END_IF;

ST_FEED:
    bHeater := TRUE;
    // 送箔必须压印头在上位，否则箔带被压住拉断
    IF bTopPos THEN
        bFeedFoil := TRUE;
    END_IF;
    rStepS := rStepS + rDtS;
    IF rStepS >= FEED_MIN_S THEN
        IF bTopPos THEN
            nState := ST_PRESS;
            rStepS := 0.0;
        ELSIF rStepS > MOVE_MAX_S THEN
            nState := ST_FAULT;
        END_IF;
    END_IF;

ST_PRESS:
    bHeater := TRUE;
    bPress := TRUE;
    rStepS := rStepS + rDtS;
    // 合压后温度允许短时下偏，不在这里回退状态，只在超时时判故障
    IF rStepS >= FEED_MIN_S THEN
        nState := ST_DWELL;
        rDwellS := 0.0;
        rStepS := 0.0;
    END_IF;

ST_DWELL:
    bHeater := TRUE;
    bPress := TRUE;
    rDwellS := rDwellS + rDtS;
    IF rDwellS >= rDwellNeedS THEN
        nState := ST_PEEL;
        rStepS := 0.0;
    END_IF;

ST_PEEL:
    // 剥离：先抬压，等上位信号到位后才算完成
    bHeater := TRUE;
    rStepS := rStepS + rDtS;
    IF bTopPos THEN
        nState := ST_DONE;
    ELSIF rStepS > MOVE_MAX_S THEN
        nState := ST_FAULT;
    END_IF;

ST_DONE:
    bHeater := TRUE;
    nCycle := nCycle + 1;
    nState := ST_IDLE;

ST_FAULT:
    // 故障态保持加热但禁止动作，等 bStop 复位
    bHeater := TRUE;
    bFault := TRUE;

ELSE
    nState := ST_IDLE;
END_CASE;
END_FUNCTION_BLOCK
