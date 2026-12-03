(*==============================================================================
 * 组件名称 (Component)  : FB_DL_HvacAhuValveRateLimit
 * 类型 (Type)           : FB（空调箱水阀开度限速与最小开度）
 * 目录 (Category)       : DL_Process
 * 功能 (Function)       : 空调箱（AHU）冷冻水阀的开度整形。两个现场必需的约束：
 *                         ① 限速——阀从 0 到 100% 若一个周期走完，水管会产生水锤、
 *                            盘管局部过冷，且送风温度剧烈摆动；
 *                         ② 最小开度——低负荷时阀全关会让盘管内水流停滞，冬季极易冻裂，
 *                            必须留一个最小通流。
 *                         本件把两者做成显式参数，并在需要全关（如停机/检修）时允许旁路。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 ASHRAE Handbook—HVAC Systems and
 *                         Equipment 关于调节阀执行器行程时间与最小流量保护的做法、
 *                         GB 50736 关于空调水系统防冻的要求独立实现；未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop / S7-1500 直接可用。
 * 接口约定 (Contract)   : rCmd 为上层 PID 输出（0..100）。限速为 %/s，按 rDt 折算本周期
 *                         允许的变化量。bAllowClose 为 TRUE 时不受最小开度限制（停机用），
 *                         FALSE 时开度不低于 rMinPos。
 * 轮次 (Round)          : AUTHOR-R124 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] bEn           : BOOL ｜ 使能；FALSE 时阀位保持
// [IN   ] rDt           : REAL ｜ 扫描间隔（秒）
// [IN   ] rCmd          : REAL ｜ 开度指令 0..100
// [IN   ] rRatePctPerSec: REAL ｜ 允许变化率（%/s），典型 10
// [IN   ] rMinPos       : REAL ｜ 最小开度（%），典型 10
// [IN   ] bAllowClose   : BOOL ｜ 允许关到 0（停机/检修）
// [OUT  ] rPos          : REAL ｜ 整形后的阀位输出（%）
// [OUT  ] bLimited      : BOOL ｜ 本周期被限速
// [OUT  ] bAtMin        : BOOL ｜ 已处于最小开度限制
// [OUT  ] rDev          : REAL ｜ 指令与输出的偏差（诊断执行器是否卡涩）
// 计算口径 / formula: 每周期允许量 = rate × rDt；输出单向逼近指令
// 调用示例 / usage: fbVl(bEn := TRUE, rDt := rScanDt, rCmd := rPidOut, rRatePctPerSec := 10.0,
//   rMinPos := 10.0, bAllowClose := bUnitStop); 阀定位器给定 := fbVl.rPos
// 扫描周期 / scan:   每周期调用；执行器行程时间的 1/5 作为限速值是稳妥起点
// 运行环境 / env:   IEC 61131-3 标准 ST；CODESYS / TwinCAT / 汇川 / S7-1500 移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本件仅通过静态编译闸，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_HvacAhuValveRateLimit
VAR_INPUT
    bEn            : BOOL;
    rDt            : REAL;
    rCmd           : REAL;
    rRatePctPerSec : REAL;
    rMinPos        : REAL;
    bAllowClose    : BOOL;
END_VAR
VAR_OUTPUT
    rPos     : REAL;
    bLimited : BOOL;
    bAtMin   : BOOL;
    rDev     : REAL;
END_VAR
VAR
    bFirst : BOOL;
    rStep  : REAL;
    rMaxStep : REAL;
    rTarget: REAL;
    rOut   : REAL;
    rMin   : REAL;
END_VAR

IF NOT bFirst THEN
    bFirst := TRUE;
    rPos := 0.0;
END_IF;

IF NOT bEn THEN
    rDev := rCmd - rPos;
    RETURN;
END_IF;

rStep := rDt;
IF rStep <= 0.0 THEN
    rStep := 0.01;
END_IF;
IF rStep > 60.0 THEN
    rStep := 60.0;
END_IF;

rMaxStep := rRatePctPerSec * rStep;
IF rMaxStep < 0.01 THEN
    rMaxStep := 0.01;
END_IF;

(* 指令整形与边界 *)
rTarget := rCmd;
IF rTarget < 0.0 THEN
    rTarget := 0.0;
END_IF;
IF rTarget > 100.0 THEN
    rTarget := 100.0;
END_IF;

rMin := rMinPos;
IF rMin < 0.0 THEN
    rMin := 0.0;
END_IF;
IF rMin > 100.0 THEN
    rMin := 100.0;
END_IF;

bLimited := FALSE;
bAtMin := FALSE;

rOut := rPos;
IF (rTarget - rPos) > rMaxStep THEN
    rOut := rPos + rMaxStep;
    bLimited := TRUE;
ELSIF (rPos - rTarget) > rMaxStep THEN
    rOut := rPos - rMaxStep;
    bLimited := TRUE;
ELSE
    rOut := rTarget;
END_IF;

(* 最小开度保护：仅在不允许全关时生效 *)
IF (NOT bAllowClose) AND (rOut < rMin) THEN
    rOut := rMin;
    bAtMin := TRUE;
END_IF;

IF rOut < 0.0 THEN
    rOut := 0.0;
END_IF;
IF rOut > 100.0 THEN
    rOut := 100.0;
END_IF;

rPos := rOut;
rDev := rCmd - rPos;

END_FUNCTION_BLOCK
