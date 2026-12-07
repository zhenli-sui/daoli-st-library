(*==============================================================================
 * 组件名称 (Component)  : FB_DL_AgvChargeScheduler
 * 类型 (Type)           : FB（电量排序 + 充电位占用管理）
 * 目录 (Category)       : DL_Process
 * 功能 (Function)       : AGV 充电派工：在充电桩有空位时，挑「最该去充的那台」——不是随机
 *                         一台，也不是固定轮询。选错代价很具体：派一台 80% 电量的车去充电，
 *                         占着桩 40 分钟，另一台 15% 的车在巷道里趴窝，整条线等它。判据是
 *                         电量低于阈值者中最低者优先，且只派空闲车（在途车不能中途去充）。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 AGV 车队管理的「低电量优先 + 机会
 *                         充电」调度惯例与 GB/T 20721 自动导引车通用要求中的运行管理条款；
 *                         未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500 直接可用；一维数组。
 * 接口约定 (Contract)   : abCharging[i]=TRUE 表示该车已占桩（计占用），占用数达 nChargers
 *                         时不再派工并置 bAllBusy；anSoc 超 0..100 自动钳位；
 *                         只在 bDispatchEn=TRUE 时派工，bDispatched 为单周期脉冲。
 * 轮次 (Round)          : AUTHOR-R123 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] bEn          : BOOL ｜ 使能
// [IN   ] bDispatchEn  : BOOL ｜ 允许派工（如调度器非急停状态）
// [IN   ] anSoc        : ARRAY[0..7] OF INT ｜ 各车剩余电量 %
// [IN   ] abBusy       : ARRAY[0..7] OF BOOL ｜ 各车是否在执行任务
// [IN   ] abCharging   : ARRAY[0..7] OF BOOL ｜ 各车是否已占桩
// [IN   ] nChargers    : INT ｜ 充电桩总数
// [IN   ] nSocLow      : INT ｜ 触发充电的电量阈值（如 30%）
// [IN   ] nSocCrit     : INT ｜ 紧急阈值（如 12%），低于此值优先于所有其他车
// [OUT  ] nSelected    : INT ｜ 选中车号；-1 无
// [OUT  ] bDispatched  : BOOL ｜ 本次派工脉冲
// [OUT  ] bAllBusy     : BOOL ｜ 桩已占满
// [OUT  ] nNeedCharge  : INT ｜ 当前需要充电的车数
// [OUT  ] nChargerUsed : INT ｜ 已占用桩数
// 调用示例 / usage: fbChg(bEn := TRUE, bDispatchEn := bSched, anSoc := anBatt,
//   abBusy := abTask, abCharging := abPlug, nChargers := 2, nSocLow := 30, nSocCrit := 12);
//   IF fbChg.nSelected >= 0 THEN nGoCharge := fbChg.nSelected; END_IF
// 扫描周期 / scan:  每周期调用一次；派工是单周期脉冲，上层需立即锁存车号
// 运行环境 / env:   IEC 61131-3 标准 ST；CODESYS / TwinCAT / 汇川 / S7-1500 移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本件仅通过静态编译闸，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_AgvChargeScheduler
VAR_INPUT
    bEn         : BOOL;
    bDispatchEn : BOOL;
    anSoc       : ARRAY[0..7] OF INT;
    abBusy      : ARRAY[0..7] OF BOOL;
    abCharging  : ARRAY[0..7] OF BOOL;
    nChargers   : INT;
    nSocLow     : INT;
    nSocCrit    : INT;
END_VAR
VAR_OUTPUT
    nSelected    : INT;
    bDispatched  : BOOL;
    bAllBusy     : BOOL;
    nNeedCharge  : INT;
    nChargerUsed : INT;
END_VAR
VAR
    i        : INT;
    nSoc     : INT;
    nUsed    : INT;
    nNeed    : INT;
    nBest    : INT;
    nBestSoc : INT;
    bCrit    : BOOL;
END_VAR

nSelected := -1;
bDispatched := FALSE;
bAllBusy := FALSE;
nNeedCharge := 0;

IF NOT bEn THEN
    RETURN;
END_IF;

IF nChargers < 1 THEN
    bAllBusy := TRUE;
    RETURN;
END_IF;

(* 桩占用与需求统计 *)
nUsed := 0;
nNeed := 0;
FOR i := 0 TO 7 DO
    IF abCharging[i] THEN
        nUsed := nUsed + 1;
    END_IF;
    nSoc := anSoc[i];
    IF nSoc < 0 THEN
        nSoc := 0;
    END_IF;
    IF nSoc > 100 THEN
        nSoc := 100;
    END_IF;
    IF (NOT abCharging[i]) AND (NOT abBusy[i]) AND (nSoc < nSocLow) THEN
        nNeed := nNeed + 1;
    END_IF;
END_FOR;
nChargerUsed := nUsed;
nNeedCharge := nNeed;

IF nUsed >= nChargers THEN
    bAllBusy := TRUE;                              (* 桩满，等待 *)
    RETURN;
END_IF;

IF (NOT bDispatchEn) OR (nNeed = 0) THEN
    RETURN;
END_IF;

(* 选车：紧急电量优先，其次电量最低；并列取小序号保证可复现 *)
nBest := -1;
nBestSoc := 101;
bCrit := FALSE;

FOR i := 0 TO 7 DO
    nSoc := anSoc[i];
    IF nSoc < 0 THEN
        nSoc := 0;
    END_IF;
    IF nSoc > 100 THEN
        nSoc := 100;
    END_IF;
    IF (NOT abCharging[i]) AND (NOT abBusy[i]) AND (nSoc < nSocLow) THEN
        IF (nSoc < nSocCrit) AND NOT bCrit THEN
            (* 出现紧急车：丢弃此前所有普通候选 *)
            bCrit := TRUE;
            nBest := i;
            nBestSoc := nSoc;
        ELSIF (nSoc < nSocCrit) AND bCrit THEN
            IF nSoc < nBestSoc THEN
                nBest := i;
                nBestSoc := nSoc;
            END_IF;
        ELSIF NOT bCrit THEN
            IF nSoc < nBestSoc THEN
                nBest := i;
                nBestSoc := nSoc;
            END_IF;
        END_IF;
    END_IF;
END_FOR;

IF nBest >= 0 THEN
    nSelected := nBest;
    bDispatched := TRUE;
END_IF;

END_FUNCTION_BLOCK
