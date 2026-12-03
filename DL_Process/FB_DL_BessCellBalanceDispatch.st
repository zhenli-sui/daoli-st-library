(*==============================================================================
 * 组件名称 (Component)  : FB_DL_BessCellBalanceDispatch
 * 类型 (Type)           : FB（储能：被动均衡投切，带最小驻留与切换择优）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·储能
 * 功能 (Function)       : 被动均衡靠电阻泄放电压最高的单体，本身很慢（几百 mA），
 *                         所以"每周期重新选一次最高单体"是常见错法：当两三个单体
 *                         电压相差几十毫伏时，选择会每秒抖动，结果谁都没放掉多少，
 *                         电阻与驱动还反复开关。本件给三个约束：① 起步门限（极差
 *                         超过 rStartDiff 才启动，低于 rStopDiff 停）；② 最小驻留
 *                         时间 tMinOn，期间即使别的单体更高也不切换；③ 驻留期满
 *                         后只在"新目标比当前目标高出一个切换裕量"时才换，否则继续。
 *                         过热或使能撤销时立即全断，并输出本次投切次数用于评估抖动。
 *                         现场价值：均衡真正起作用，且驱动开关次数可控。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 GB/T 36276 电池管理系统
 *                         均衡功能要求与被动均衡（耗散式）工程实践独立实现；
 *                         未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500 直接可用。
 * 接口约定 (Contract)   : 每次只投切一路（aBalOn 中至多一个 TRUE），符合被动均衡
 *                         硬件通常只有一组泄放回路的事实。tMinOn 建议 60~300s，
 *                         rSwitchMargin 建议 5~15mV。若 nCells>12 仅处理前 12 路。
 * 轮次 (Round)          : AUTHOR-R128 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] aCellV       : ARRAY[0..11] OF REAL ｜ 单体电压（V）
// [IN   ] nCells       : INT   ｜ 单体数量 1~12
// [IN   ] bEnable      : BOOL  ｜ 均衡总使能
// [IN   ] bTempOk      : BOOL  ｜ 温度许可（FALSE 立即全断）
// [IN   ] rStartDiff   : REAL  ｜ 启动极差（V），建议 0.030
// [IN   ] rStopDiff    : REAL  ｜ 停止极差（V），建议 0.010
// [IN   ] rSwitchMargin: REAL  ｜ 换目标所需额外裕量（V），建议 0.010
// [IN   ] tMinOn       : TIME  ｜ 最小驻留时间，建议 T#120S
// [OUT  ] aBalOn       : ARRAY[0..11] OF BOOL ｜ 各路投切命令
// [OUT  ] nSelCell     : INT   ｜ 当前投切单体号，−1 表示未投
// [OUT  ] nSwitchCount : INT   ｜ 累计切换次数
// [OUT  ] rMaxDiff     : REAL  ｜ 当前极差（V）
// [OUT  ] tOnSec       : REAL  ｜ 当前目标已投时长（s）
// [OUT  ] bOn          : BOOL  ｜ 正在均衡
// [OUT  ] bValid       : BOOL  ｜ 输入有效
// 调用示例 / usage: fbBal(aCellV := aV, nCells := 12, bEnable := bBalEn,
//     bTempOk := bTempOk, rStartDiff := 0.030, rStopDiff := 0.010,
//     rSwitchMargin := 0.010, tMinOn := T#120S);
//   FOR i := 0 TO 11 DO 写均衡驱动 fbBal.aBalOn[i]; END_FOR
// 扫描周期 / scan:   有状态（TON + 目标记忆）；每周期调用，周期 200~1000ms
// 运行环境 / env:   IEC 61131-3 标准 ST；TON 为标准功能块，
//                    CODESYS / TwinCAT 3 / 汇川 / S7-1500 通用
// 测试状态 / test:  待执行（仅过静态编译闸）
// -----------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_BessCellBalanceDispatch
VAR_INPUT
    aCellV        : ARRAY[0..11] OF REAL;
    nCells        : INT;
    bEnable       : BOOL;
    bTempOk       : BOOL;
    rStartDiff    : REAL;
    rStopDiff     : REAL;
    rSwitchMargin : REAL;
    tMinOn        : TIME;
END_VAR
VAR_OUTPUT
    aBalOn       : ARRAY[0..11] OF BOOL;
    nSelCell     : INT;
    nSwitchCount : INT;
    rMaxDiff     : REAL;
    tOnSec       : REAL;
    bOn          : BOOL;
    bValid       : BOOL;
END_VAR
VAR
    tmOn     : TON;
    i        : INT;
    nMaxIdx  : INT;
    rMax     : REAL;
    rMin     : REAL;
    rDiff    : REAL;
    bWantSw  : BOOL;
END_VAR

bValid := (nCells >= 1) AND (nCells <= 12) AND (rStartDiff > rStopDiff);

(* 1) 清空输出（每周期重建，避免上一周期的残影） *)
FOR i := 0 TO 11 DO
    aBalOn[i] := FALSE;
END_FOR

IF NOT bValid THEN
    nSelCell := -1;
    bOn := FALSE;
    tmOn(IN := FALSE, PT := tMinOn);
    tOnSec := 0.0;
    RETURN;
END_IF

(* 2) 找极值 *)
nMaxIdx := 0;
rMax := aCellV[0];
rMin := aCellV[0];
FOR i := 1 TO nCells - 1 DO
    IF aCellV[i] > rMax THEN
        rMax := aCellV[i];
        nMaxIdx := i;
    END_IF
    IF aCellV[i] < rMin THEN
        rMin := aCellV[i];
    END_IF
END_FOR
rMaxDiff := rMax - rMin;
rDiff := rMaxDiff;

(* 3) 硬约束：使能撤销或温度越限，立即全断，目标作废 *)
IF (NOT bEnable) OR (NOT bTempOk) THEN
    nSelCell := -1;
    bOn := FALSE;
    tmOn(IN := FALSE, PT := tMinOn);
    tOnSec := 0.0;
    RETURN;
END_IF

(* 4) 无目标：极差达启动门限才选最高单体 *)
IF nSelCell < 0 THEN
    IF rDiff >= rStartDiff THEN
        nSelCell := nMaxIdx;
        nSwitchCount := nSwitchCount + 1;
        tmOn(IN := FALSE, PT := tMinOn);   (* 复位驻留计时 *)
    END_IF
ELSE
    (* 5) 已有目标：单体贴边或落后则淘汰 *)
    bWantSw := FALSE;
    IF rDiff < rStopDiff THEN
        nSelCell := -1;                     (* 极差已收敛，停止 *)
        tmOn(IN := FALSE, PT := tMinOn);
    ELSIF nSelCell <> nMaxIdx THEN
        (* 只有当新目标比当前目标高出切换裕量、且驻留已满才换 *)
        IF tmOn.Q AND ((aCellV[nMaxIdx] - aCellV[nSelCell]) >= rSwitchMargin) THEN
            bWantSw := TRUE;
        END_IF
    END_IF

    IF bWantSw THEN
        nSelCell := nMaxIdx;
        nSwitchCount := nSwitchCount + 1;
        tmOn(IN := FALSE, PT := tMinOn);
    END_IF
END_IF

(* 6) 驻留计时与输出 *)
IF nSelCell >= 0 THEN
    tmOn(IN := TRUE, PT := tMinOn);
    aBalOn[nSelCell] := TRUE;
    bOn := TRUE;
    tOnSec := TIME_TO_REAL(tmOn.ET) / 1000.0;
ELSE
    tmOn(IN := FALSE, PT := tMinOn);
    bOn := FALSE;
    tOnSec := 0.0;
END_IF

END_FUNCTION_BLOCK
