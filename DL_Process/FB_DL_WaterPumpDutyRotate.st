(*==============================================================================
 * 组件名称 (Component)  : FB_DL_WaterPumpDutyRotate
 * 类型 (Type)           : FB（4 台泵轮换调度，跨周期保持）
 * 目录 (Category)       : DL_Process
 * 功能 (Function)       : 水泵组轮换控制：按累计运行时长把「先启」的位次轮流分给最闲的
 *                         那台，故障/检修泵自动退出轮换。避免备用泵长期不动导致轴承锈死、
 *                         机械密封干裂——这是泵房最常见的「备而不用、用时不能」问题。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 CJJ 58《城镇供水厂运行维护及安全
 *                         技术规程》水泵机组轮换运行要求、GB 50265《泵站设计标准》对
 *                         备用机组定期切换的规定，以及 IEC 61131-3 第 3 版数组与排序
 *                         语义；未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop / S7-1500 直接可用；
 *                         排序用选择排序就地实现，不用平台排序函数，零厂商方言。
 * 接口约定 (Contract)   : 需求台数 nDemand 超过健康泵数时，按健康泵全开并置 bShortage
 *                         （联锁层应据此降负荷或报警，而不是硬撑）。运行时长由调用方
 *                         传入（建议取本库 FB_DL_RuntimeMeter 的累计值），本块不自计时，
 *                         避免与已有计时件重复记账。轮换只在「需求台数变化」或「健康
 *                         集合变化」时重算，其余扫描保持原分配，防止每小时切泵抖动。
 * 轮次 (Round)          : AUTHOR-R122 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] bEn        : BOOL  ｜ 使能；FALSE 时全停并清分配
// [IN   ] nDemand    : INT   ｜ 需求运行台数 0..4
// [IN   ] aHealthy   : ARRAY[0..3] OF BOOL ｜ 各泵健康（可投运）状态
// [IN   ] aRunHours  : ARRAY[0..3] OF LREAL ｜ 各泵累计运行小时（由调用方提供）
// [IN   ] bForceRotate : BOOL ｜ 上升沿强制重算轮换（检修后人工干预）
// [OUT  ] aCmd       : ARRAY[0..3] OF BOOL  ｜ 各泵启停指令
// [OUT  ] nLeadIdx   : INT   ｜ 当前先启泵索引；-1 = 无
// [OUT  ] nRunCnt    : INT   ｜ 实际指令运行台数
// [OUT  ] bShortage  : BOOL  ｜ TRUE = 健康泵不足需求台数
// [OUT  ] bChanged   : BOOL  ｜ TRUE = 本扫描发生了分配变化（供记事件）
// 选择口径 / rule: 在健康泵中按 aRunHours 升序（相等取索引小者）排名，取前 nDemand 台；
//   排序结果决定 aCmd，先启泵为排名第一
// 调用示例 / usage: fbRot(bEn := TRUE, nDemand := 2, aHealthy := aPumpOk,
//   aRunHours := aPumpHrs, bForceRotate := FALSE);
//   aPumpStart := fbRot.aCmd;   // 直接写各泵启动输出
// 扫描周期 / scan:  每扫描调用一次；分配仅在条件变化时重算，CPU 开销可忽略
// 运行环境 / env:   IEC 61131-3 标准 ST；CODESYS / TwinCAT / 汇川 / S7-1500 移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本件仅通过静态编译闸，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_WaterPumpDutyRotate
VAR_INPUT
    bEn          : BOOL;
    nDemand      : INT;
    aHealthy     : ARRAY[0..3] OF BOOL;
    aRunHours    : ARRAY[0..3] OF LREAL;
    bForceRotate : BOOL;
END_VAR
VAR_OUTPUT
    aCmd      : ARRAY[0..3] OF BOOL;
    nLeadIdx  : INT;
    nRunCnt   : INT;
    bShortage : BOOL;
    bChanged  : BOOL;
END_VAR
VAR
    aIdx     : ARRAY[0..3] OF INT;
    nHealthy : INT;
    i        : INT;
    k        : INT;
    nTmp     : INT;
    bPrevForce : BOOL;
    nPrevDemand : INT;
    nPrevHealthy : INT;
    bNeedCalc : BOOL;
END_VAR

bChanged := FALSE;

IF NOT bEn THEN
    FOR i := 0 TO 3 DO
        aCmd[i] := FALSE;
    END_FOR;
    nLeadIdx := -1;
    nRunCnt := 0;
    bShortage := FALSE;
    nPrevDemand := -1;
    nPrevHealthy := -1;
    RETURN;
END_IF;

(* 统计健康泵并按运行小时升序排名（选择排序，4 元素足够） *)
nHealthy := 0;
FOR i := 0 TO 3 DO
    IF aHealthy[i] THEN
        aIdx[nHealthy] := i;
        nHealthy := nHealthy + 1;
    END_IF;
END_FOR;

FOR i := 0 TO 2 DO
    k := i;
    FOR nTmp := i + 1 TO 3 DO
        IF nTmp < nHealthy THEN
            IF aRunHours[aIdx[nTmp]] < aRunHours[aIdx[k]] THEN
                k := nTmp;
            END_IF;
        END_IF;
    END_FOR;
    IF k <> i THEN
        nTmp := aIdx[i];
        aIdx[i] := aIdx[k];
        aIdx[k] := nTmp;
    END_IF;
END_FOR;

(* 仅当需求/健康集合变化或强制轮换时重算，抑制切换抖动 *)
bNeedCalc := (nDemand <> nPrevDemand) OR (nHealthy <> nPrevHealthy) OR
             (bForceRotate AND (NOT bPrevForce));

IF bNeedCalc OR (nPrevDemand < 0) THEN
    FOR i := 0 TO 3 DO
        aCmd[i] := FALSE;
    END_FOR;

    IF nDemand > nHealthy THEN
        bShortage := TRUE;
        nRunCnt := nHealthy;
    ELSE
        bShortage := FALSE;
        IF nDemand < 0 THEN
            nRunCnt := 0;
        ELSE
            nRunCnt := nDemand;
        END_IF;
    END_IF;

    FOR i := 0 TO 3 DO
        IF i < nRunCnt THEN
            aCmd[aIdx[i]] := TRUE;
        END_IF;
    END_FOR;

    IF nRunCnt > 0 THEN
        nLeadIdx := aIdx[0];
    ELSE
        nLeadIdx := -1;
    END_IF;
    bChanged := TRUE;
END_IF;

bPrevForce := bForceRotate;
nPrevDemand := nDemand;
nPrevHealthy := nHealthy;

END_FUNCTION_BLOCK
