(*==============================================================================
 * 组件名称 (Component)  : FB_DL_FeederLoadShedSeq
 * 类型 (Type)           : FB（馈线减载轮次执行）
 * 目录 (Category)       : DL_Process
 * 功能 (Function)       : 功率缺额出现时，按预先设定的切除优先级逐条累加负荷，直到
 *                         覆盖缺额为止，输出本轮要切的馈线清单与实际切除功率。
 *                         关键细节：切到「恰好够」而不是「切得越多越安全」——
 *                         过切会让频率过冲，随后又要恢复，现场常见这种来回摆动。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 DL/T 5153（厂用电负荷按重要性
 *                         分级）与 GB 50062（电力装置的继电保护与自动装置设计规范）
 *                         关于减载顺序与欠切原则独立实现；未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500 直接可用；
 *                         选择排序按优先级升序（不使用倒序循环，兼容无 DOWNTO 编译器）。
 * 接口约定 (Contract)   : anPriority 数值越小越先切除（1 = 最优先）；仅在线馈线参与；
 *                         覆盖缺额后立即停止，不再多切；bInvalid=TRUE 表示入参非法。
 * 轮次 (Round)          : AUTHOR-R125 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] bEn        : BOOL ｜ 使能
// [IN   ] bShedReq   : BOOL ｜ 减载请求（缺额已确认）
// [IN   ] rDeficitKw : REAL ｜ 需要切除的功率缺额（kW）
// [IN   ] nCount     : INT ｜ 馈线条数 0..8
// [IN   ] arLoadKw   : ARRAY[0..7] OF REAL ｜ 各馈线当前负荷（kW）
// [IN   ] anPriority : ARRAY[0..7] OF INT ｜ 切除优先级（小者先切）
// [IN   ] abOnline   : ARRAY[0..7] OF BOOL ｜ 在线可切（检修/备用线不参与）
// [OUT  ] abShedCmd  : ARRAY[0..7] OF BOOL ｜ 本轮切除命令
// [OUT  ] nShedCount : INT ｜ 切线条数
// [OUT  ] rShedKw    : REAL ｜ 实际切除总功率
// [OUT  ] bCovered   : BOOL ｜ 缺额已覆盖
// [OUT  ] rResidualKw: REAL ｜ 未能覆盖的残余缺额
// [OUT  ] bInvalid   : BOOL ｜ 入参非法
// 计算口径 / formula: 按优先级升序累加负荷，累计 ≥ 缺额即停；残余 = 缺额 − 切除量
// 调用示例 / usage: fbLs(bEn := TRUE, bShedReq := bUfls, rDeficitKw := rDef,
//   nCount := 8, arLoadKw := arLoad, anPriority := anPri, abOnline := abOn);
//   FOR i := 0 TO 7 DO IF fbLs.abShedCmd[i] THEN 输出跳闸 END_IF END_FOR
// 扫描周期 / scan:    减载动作时调用一次；命令为单次计算（保持由上层锁存）
// 运行环境 / env:   IEC 61131-3 标准 ST；CODESYS / TwinCAT / 汇川 / S7-1500 移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本件仅通过静态编译闸，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_FeederLoadShedSeq
VAR_INPUT
    bEn        : BOOL;
    bShedReq   : BOOL;
    rDeficitKw : REAL;
    nCount     : INT;
    arLoadKw   : ARRAY[0..7] OF REAL;
    anPriority : ARRAY[0..7] OF INT;
    abOnline   : ARRAY[0..7] OF BOOL;
END_VAR
VAR_OUTPUT
    abShedCmd  : ARRAY[0..7] OF BOOL;
    nShedCount : INT;
    rShedKw    : REAL;
    bCovered   : BOOL;
    rResidualKw: REAL;
    bInvalid   : BOOL;
END_VAR
VAR
    abUsed : ARRAY[0..7] OF BOOL;
    i      : INT;
    j      : INT;
    nN     : INT;
    nBest  : INT;
    nBestP : INT;
    rAcc   : REAL;
    rLd    : REAL;
END_VAR

FOR i := 0 TO 7 DO
    abShedCmd[i] := FALSE;
    abUsed[i] := FALSE;
END_FOR;
nShedCount := 0;
rShedKw := 0.0;
bCovered := FALSE;
rResidualKw := 0.0;
bInvalid := FALSE;

IF NOT bEn THEN
    RETURN;
END_IF;

nN := nCount;
IF nN < 0 THEN
    bInvalid := TRUE;
    nN := 0;
END_IF;
IF nN > 8 THEN
    bInvalid := TRUE;
    nN := 8;
END_IF;

IF rDeficitKw < 0.0 THEN
    bInvalid := TRUE;
    RETURN;
END_IF;

IF (NOT bShedReq) OR (rDeficitKw <= 0.0) THEN
    rResidualKw := rDeficitKw;
    RETURN;
END_IF;

rAcc := 0.0;

(* 逐轮取优先级最高（数值最小）的在线未选项 *)
WHILE (rAcc < rDeficitKw) AND (nShedCount < nN) DO
    nBest := -1;
    nBestP := 32767;
    i := 0;
    WHILE i < nN DO
        IF (NOT abUsed[i]) AND abOnline[i] THEN
            (* 严格小于：同优先级取下标小者（先投运先切） *)
            IF anPriority[i] < nBestP THEN
                nBest := i;
                nBestP := anPriority[i];
            END_IF;
        END_IF;
        i := i + 1;
    END_WHILE;

    IF nBest >= 0 THEN
        abUsed[nBest] := TRUE;
        abShedCmd[nBest] := TRUE;
        rLd := arLoadKw[nBest];
        IF rLd > 0.0 THEN
            rAcc := rAcc + rLd;
        END_IF;
        nShedCount := nShedCount + 1;
    ELSE
        rAcc := rDeficitKw;                    (* 无可切项，退出循环 *)
    END_IF;
END_WHILE;

rShedKw := rAcc;
IF rAcc >= rDeficitKw THEN
    bCovered := TRUE;
    rResidualKw := 0.0;
ELSE
    rResidualKw := rDeficitKw - rAcc;
END_IF;

END_FUNCTION_BLOCK
