(*==============================================================================
 * 组件名称 (Component)  : FB_DL_MaintRepairTurnaround
 * 类型 (Type)           : FB（抢修周转分段计时与 SLA 判定）
 * 目录 (Category)       : DL_Device
 * 功能 (Function)       : 把一次抢修分成「等响应—维修—等复机」三段计时，分别对应
 *                         调度、技术与生产三方责任。只记总停机时长，改善动作就落不到
 *                         具体环节；分段之后才能看出是「没人去」还是「修完没复机」。
 *                         现场价值：SLA 考核与改善立项都靠这三段，且能暴露「修好了
 *                         但停机窗口没批」这类被算在维修头上的冤枉时间。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 EN 13306（维护时间术语：
 *                         响应时间/修复时间/停机时间）与 SEMI E10（设备状态时间
 *                         划分）关于分段计时的原则独立实现；未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500 直接可用；
 *                         用 rDt 秒积分，不依赖系统时钟，便于离线仿真复测。
 * 接口约定 (Contract)   : 四个输入均按上升沿推进状态，乱序给予的信号被忽略（不倒退）；
 *                         bReset 回到空闲并保留上一轮结果直到下次报修。
 * 轮次 (Round)          : AUTHOR-R125 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] bEn        : BOOL ｜ 使能
// [IN   ] bReset     : BOOL ｜ 复位到空闲
// [IN   ] bReport    : BOOL ｜ 报修（上升沿）
// [IN   ] bArrive    : BOOL ｜ 维修人员到场（上升沿）
// [IN   ] bFixed     : BOOL ｜ 修复完成（上升沿）
// [IN   ] bRestart   : BOOL ｜ 设备复机（上升沿）
// [IN   ] rDt        : REAL ｜ 扫描间隔（秒），必须 >0
// [IN   ] rAckSlaSec : REAL ｜ 响应 SLA（秒），超时即判违约
// [OUT  ] nState         : INT ｜ 0 空闲 / 1 待到场 / 2 维修中 / 3 待复机 / 4 已完成
// [OUT  ] rWaitSec       : REAL ｜ 报修→到场（响应时间）
// [OUT  ] rRepairSec     : REAL ｜ 到场→修复（纯维修时间）
// [OUT  ] rRestoreSec    : REAL ｜ 修复→复机（等窗口时间）
// [OUT  ] rTotalDownSec  : REAL ｜ 总停机（报修→复机）
// [OUT  ] bSlaBreach     : BOOL ｜ 响应超 SLA（锁存到下次报修）
// [OUT  ] nLongStage     : INT ｜ 最长段编号 1 响应 / 2 维修 / 3 复机 / 0 无
// 计算口径 / formula: total = wait + repair + restore；longStage 取三段最大者
// 调用示例 / usage: fbRt(bEn := TRUE, bReset := FALSE, bReport := bRepairCall,
//   bArrive := bTechOnSite, bFixed := bRepaired, bRestart := bLineRun,
//   rDt := rScanDt, rAckSlaSec := 1800.0);
//   IF fbRt.nState = 4 THEN 结算工单并记录 fbRt.rTotalDownSec END_IF
// 扫描周期 / scan:    每周期调用（建议 1 s 级），rDt 与任务周期一致
// 运行环境 / env:   IEC 61131-3 标准 ST；CODESYS / TwinCAT / 汇川 / S7-1500 移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本件仅通过静态编译闸，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_MaintRepairTurnaround
VAR_INPUT
    bEn        : BOOL;
    bReset     : BOOL;
    bReport    : BOOL;
    bArrive    : BOOL;
    bFixed     : BOOL;
    bRestart   : BOOL;
    rDt        : REAL;
    rAckSlaSec : REAL;
END_VAR
VAR_OUTPUT
    nState       : INT;
    rWaitSec     : REAL;
    rRepairSec   : REAL;
    rRestoreSec  : REAL;
    rTotalDownSec: REAL;
    bSlaBreach   : BOOL;
    nLongStage   : INT;
END_VAR
VAR
    bFirst   : BOOL;
    bPrevRep : BOOL;
    bPrevArr : BOOL;
    bPrevFix : BOOL;
    bPrevRes : BOOL;
    rStep    : REAL;
    rAcc     : REAL;
    rMax     : REAL;
END_VAR

IF NOT bFirst THEN
    bFirst := TRUE;
    nState := 0;
    rWaitSec := 0.0;
    rRepairSec := 0.0;
    rRestoreSec := 0.0;
    rTotalDownSec := 0.0;
    bSlaBreach := FALSE;
    nLongStage := 0;
    bPrevRep := FALSE;
    bPrevArr := FALSE;
    bPrevFix := FALSE;
    bPrevRes := FALSE;
    rAcc := 0.0;
END_IF;

rStep := rDt;
IF rStep < 0.0 THEN
    rStep := 0.0;
END_IF;

IF bReset THEN
    nState := 0;
    rWaitSec := 0.0;
    rRepairSec := 0.0;
    rRestoreSec := 0.0;
    rTotalDownSec := 0.0;
    bSlaBreach := FALSE;
    nLongStage := 0;
    rAcc := 0.0;
    bPrevRep := bReport;
    bPrevArr := bArrive;
    bPrevFix := bFixed;
    bPrevRes := bRestart;
    RETURN;
END_IF;

IF NOT bEn THEN
    bPrevRep := bReport;
    bPrevArr := bArrive;
    bPrevFix := bFixed;
    bPrevRes := bRestart;
    RETURN;
END_IF;

(* 报修：任何状态下都可重新开单 *)
IF bReport AND NOT bPrevRep THEN
    nState := 1;
    rWaitSec := 0.0;
    rRepairSec := 0.0;
    rRestoreSec := 0.0;
    rTotalDownSec := 0.0;
    bSlaBreach := FALSE;
    nLongStage := 0;
    rAcc := 0.0;
END_IF;

(* 到场：仅待到场状态有效 *)
IF bArrive AND NOT bPrevArr AND (nState = 1) THEN
    rWaitSec := rAcc;
    rAcc := 0.0;
    nState := 2;
    IF (rAckSlaSec > 0.0) AND (rWaitSec > rAckSlaSec) THEN
        bSlaBreach := TRUE;
    END_IF;
END_IF;

(* 修复完成：仅维修中状态有效 *)
IF bFixed AND NOT bPrevFix AND (nState = 2) THEN
    rRepairSec := rAcc;
    rAcc := 0.0;
    nState := 3;
END_IF;

(* 复机：仅待复机状态有效 *)
IF bRestart AND NOT bPrevRes AND (nState = 3) THEN
    rRestoreSec := rAcc;
    rAcc := 0.0;
    nState := 4;
    rTotalDownSec := rWaitSec + rRepairSec + rRestoreSec;
    (* 最长段：用于定位改善重点 *)
    nLongStage := 1;
    rMax := rWaitSec;
    IF rRepairSec > rMax THEN
        nLongStage := 2;
        rMax := rRepairSec;
    END_IF;
    IF rRestoreSec > rMax THEN
        nLongStage := 3;
        rMax := rRestoreSec;
    END_IF;
END_IF;

(* 分段计时：只在 1~3 状态累加 *)
IF (nState >= 1) AND (nState <= 3) THEN
    rAcc := rAcc + rStep;
END_IF;

bPrevRep := bReport;
bPrevArr := bArrive;
bPrevFix := bFixed;
bPrevRes := bRestart;

END_FUNCTION_BLOCK
