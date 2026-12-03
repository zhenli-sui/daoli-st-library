(*==============================================================================
 * 组件名称 (Component)  : FB_DL_AlarmCauseEffectMask
 * 类型 (Type)           : FB（组合屏蔽 + 事件计数）
 * 目录 (Category)       : DL_Device
 * 功能 (Function)       : 原因-后果（cause & effect）屏蔽矩阵。某条原因成立时，把它必然
 *                         引发的后果报警压掉，只保留根因。典型场景：液压站停泵（原因）
 *                         必然导致夹紧压力低、主轴润滑低、夹具未到位三条后果，三条同时
 *                         弹出会把真正的根因埋掉。矩阵用 8×8 位图配置，运行期零改码。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 IEC 61508-1 第 7 章安全相关系统
 *                         的原因-后果矩阵（C&E matrix）描述方式与 IEC 62682 第 8 章报警
 *                         抑制须可审计的要求；未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop / S7-1500 直接可用；
 *                         位图用 WORD，移位用已声明 DWORD 变量，规避字面量推断差异。
 * 接口约定 (Contract)   : awMask[i] 的第 j 位为 1 表示「原因 i 屏蔽后果 j」；自身屏蔽
 *                         自身（i=j）无意义，内部忽略；屏蔽不会改写原始报警，只影响
 *                         呈现输出 aOutEffect，原始值由调用方保留，便于事后追溯。
 * 轮次 (Round)          : AUTHOR-R123 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] bEn       : BOOL ｜ 使能；FALSE 时 aOutEffect 直通 aEffect
// [IN   ] aCause    : ARRAY[0..7] OF BOOL ｜ 原因位（根因侧）
// [IN   ] aEffect   : ARRAY[0..7] OF BOOL ｜ 后果位（原始报警）
// [IN   ] awMask    : ARRAY[0..7] OF WORD ｜ 屏蔽矩阵，行 = 原因，位 = 后果
// [OUT  ] aOutEffect: ARRAY[0..7] OF BOOL ｜ 屏蔽后的呈现报警
// [OUT  ] nSuppressed : INT ｜ 本次被屏蔽的条数
// [OUT  ] bAnySuppressed : BOOL ｜ 存在屏蔽动作（HMI 显示「已按根因归并」）
// [OUT  ] nMaskEvents : DINT ｜ 累计屏蔽次数（上升沿计一次，供审计）
// 调用示例 / usage: fbCE(bEn := TRUE, aCause := aC, aEffect := aE, awMask := awM);
//   FOR i := 0 TO 7 DO bShow[i] := fbCE.aOutEffect[i]; END_FOR
// 扫描周期 / scan:  每周期调用一次；矩阵宜在初始化时由配方装载，避免运行期频繁改写
// 运行环境 / env:   IEC 61131-3 标准 ST；CODESYS / TwinCAT / 汇川 / S7-1500 移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本件仅通过静态编译闸，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_AlarmCauseEffectMask
VAR_INPUT
    bEn    : BOOL;
    aCause : ARRAY[0..7] OF BOOL;
    aEffect: ARRAY[0..7] OF BOOL;
    awMask : ARRAY[0..7] OF WORD;
END_VAR
VAR_OUTPUT
    aOutEffect     : ARRAY[0..7] OF BOOL;
    nSuppressed    : INT;
    bAnySuppressed : BOOL;
    nMaskEvents    : DINT;
END_VAR
VAR
    i       : INT;
    j       : INT;
    wBits   : WORD;
    dwBits  : DWORD;
    dwOne   : DWORD;
    bSup    : BOOL;
    bPrevAny: BOOL;
END_VAR

nSuppressed := 0;
bAnySuppressed := FALSE;

IF NOT bEn THEN
    FOR i := 0 TO 7 DO
        aOutEffect[i] := aEffect[i];
    END_FOR;
    bPrevAny := FALSE;
    RETURN;
END_IF;

FOR j := 0 TO 7 DO
    bSup := FALSE;
    dwOne := 16#00000001;
    FOR i := 0 TO 7 DO
        IF (i <> j) AND aCause[i] THEN
            wBits := awMask[i];
            dwBits := WORD_TO_DWORD(wBits);
            IF (SHR(dwBits, j) AND dwOne) <> 0 THEN
                bSup := TRUE;                      (* 原因 i 已声明会引发后果 j *)
            END_IF;
        END_IF;
    END_FOR;
    aOutEffect[j] := aEffect[j] AND NOT bSup;
    IF bSup AND aEffect[j] THEN
        nSuppressed := nSuppressed + 1;
        bAnySuppressed := TRUE;
    END_IF;
END_FOR;

(* 屏蔽事件计数：整组由「无屏蔽」变为「有屏蔽」记一次 *)
IF bAnySuppressed AND NOT bPrevAny THEN
    nMaskEvents := nMaskEvents + 1;
END_IF;
bPrevAny := bAnySuppressed;

END_FUNCTION_BLOCK
