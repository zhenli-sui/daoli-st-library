(*==============================================================================
 * 组件名称 (Component)  : FB_DL_AlarmGroupInhibit
 * 类型 (Type)           : FB（限时屏蔽 + 自动到期解除，跨周期保持）
 * 目录 (Category)       : DL_Device
 * 功能 (Function)       : 报警组限时屏蔽（抑制）：检修/试车期间把一组报警整体压住，屏蔽
 *                         期满自动恢复，不需要人记得「记得取消屏蔽」——现场忘记取消
 *                         屏蔽导致的安全事故，绝大多数源于无到期机制的屏蔽开关。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 IEC 62682 第 8 章「报警抑制
 *                         （suppression）必须有时限并留审计痕迹」、ISA-18.2 同项规定，
 *                         以及 IEC 61131-3 第 3 版 TON 语义；未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop / S7-1500 直接可用；
 *                         仅依赖标准 TON，零厂商方言。
 * 接口约定 (Contract)   : tInhibit ≤ 0 视为「无期限屏蔽」，此时不启动计时、bMasked 完全
 *                         跟随 bInhibit（仅供调试，生产配置应禁用）；tInhibit > 0 时
 *                         期满立即解除屏蔽并置 bExpired=TRUE 一个扫描周期供审计记录。
 *                         本块只管「是否屏蔽」，被屏蔽的报警是否仍入 SOE 由上层决定
 *                         （建议：屏蔽期内仍记录，但不驱动声光）。
 * 轮次 (Round)          : AUTHOR-R122 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] bEn      : BOOL  ｜ 使能；FALSE 时清除屏蔽状态
// [IN   ] bInhibit : BOOL  ｜ 屏蔽请求（检修开关/触摸屏按钮，电平有效）
// [IN   ] tInhibit : TIME  ｜ 屏蔽时长，如 T#2H；≤0 表示无期限（不推荐用于生产）
// [OUT  ] bMasked  : BOOL  ｜ TRUE = 当前处于屏蔽中，被屏蔽组的报警不驱动声光
// [OUT  ] tRemain  : TIME  ｜ 剩余屏蔽时间；无期限屏蔽时为 T#0S
// [OUT  ] bExpired : BOOL  ｜ TRUE = 本次屏蔽刚到期解除（单扫描脉冲，供审计留痕）
// 计时口径 / rule: TON(IN := bInhibit AND bEn, PT := tInhibit)；bMasked = bInhibit 且
//   未到 PT；请求撤销时计时立即复位，下次屏蔽从满时长重新计
// 调用示例 / usage: fbInh(bEn := TRUE, bInhibit := bMaintMode, tInhibit := T#2H);
//   IF NOT fbInh.bMasked THEN bSmokeAlarmLamp := bSmokeRaw; END_IF;
// 扫描周期 / scan:  每扫描调用一次；TON 需连续调用，勿在条件分支内跳过调用
// 运行环境 / env:   IEC 61131-3 标准 ST；CODESYS / TwinCAT / 汇川 / S7-1500 移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本件仅通过静态编译闸，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_AlarmGroupInhibit
VAR_INPUT
    bEn      : BOOL;
    bInhibit : BOOL;
    tInhibit : TIME;
END_VAR
VAR_OUTPUT
    bMasked  : BOOL;
    tRemain  : TIME;
    bExpired : BOOL;
END_VAR
VAR
    tonI  : TON;
    bWas  : BOOL;
END_VAR

bExpired := FALSE;

IF NOT bEn THEN
    bMasked := FALSE;
    tRemain := T#0S;
    bWas := FALSE;
    tonI(IN := FALSE, PT := tInhibit);
    RETURN;
END_IF;

IF tInhibit <= T#0S THEN
    (* 无期限屏蔽：仅调试用，无到期机制 *)
    bMasked := bInhibit;
    tRemain := T#0S;
    tonI(IN := FALSE, PT := tInhibit);
    bWas := bInhibit;
    RETURN;
END_IF;

tonI(IN := bInhibit, PT := tInhibit);

IF bInhibit THEN
    IF tonI.Q THEN
        bMasked := FALSE;                        (* 到期自动解除 *)
        tRemain := T#0S;
        IF bWas THEN
            bExpired := TRUE;                    (* 由屏蔽中→解除：单扫描脉冲 *)
        END_IF;
    ELSE
        bMasked := TRUE;
        tRemain := tInhibit - tonI.ET;
    END_IF;
ELSE
    bMasked := FALSE;
    tRemain := T#0S;
END_IF;

bWas := bMasked;

END_FUNCTION_BLOCK
