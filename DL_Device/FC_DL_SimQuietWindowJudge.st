(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SimQuietWindowJudge
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Device ｜ 桶 B8 设备工艺测试仿真·判定与激励
 * 功能 (Function)       :
 *   "静默窗口"判定：自上次事件起，若已连续无事件达到要求时长，判为静默成立。
 *   用于仿真回放中确认"设备确实停稳了再取基线"、"联锁触发后确实静默了"。
 *   ① 只收一个"上次事件时标"：事件计数、去抖由上游负责，本件不猜；
 *   ② 时标倒退（tNow < tLastEvent）必须判非法而不是"静默时长 0"——控制器校时、
 *      仿真时基重置都会出现倒退，静默时长算成负数会让"停稳"永远为假或永远为真；
 *   ③ 要求时长 ≤0 视为不设要求（恒成立），但输出实际静默时长供记录。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 ISA-18.2 中"报警静默/搁置"
 *                         的持续时间语义，与 IEC 61508-3 表 A.2 对"无扰动确认"
 *                         （确认前观察窗）的做法
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；TIME 运算
 * 接口约定 (Contract)   : tNow / tLastEvent 同一时基；tReqQuiet ≥ T#0s
 * 轮次 (Round)          : AUTHOR-R142 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN ] tLastEvent : TIME ｜ 上次事件时标（无事件时可给一个足够早的时标）
// [IN ] tNow       : TIME ｜ 当前时标
// [IN ] tReqQuiet  : TIME ｜ 要求的静默时长
// [OUT] bQuiet     : BOOL ｜ 静默是否已成立
// [OUT] tQuiet     : TIME ｜ 实际静默时长（时标倒退时为 0）
// [OUT] bBad       : BOOL ｜ 时标倒退（视为非法，不做静默判定）
// [RET] 可判定      : BOOL（= NOT bBad）
// 计算口径 / formula: tQuiet = tNow - tLastEvent；quiet = tQuiet ≥ tReqQuiet
// 调用示例 / usage:
//   // 最后事件在 12:00:00，当前 12:00:05，要求静默 3 s → 成立
//   bOk := FC_DL_SimQuietWindowJudge(tLastEvent := tEvt, tNow := tCur,
//            tReqQuiet := T#3s, bQuiet => bQ, tQuiet => tQ, bBad => bB);
// 扫描周期 / scan:  每周期调用一次即可；无状态，可重入
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_SimQuietWindowJudge : BOOL
VAR_INPUT
    tLastEvent : TIME;
    tNow       : TIME;
    tReqQuiet  : TIME;
END_VAR
VAR_OUTPUT
    bQuiet     : BOOL;
    tQuiet     : TIME;
    bBad       : BOOL;
END_VAR

FC_DL_SimQuietWindowJudge := FALSE;
bQuiet := FALSE; tQuiet := T#0s; bBad := FALSE;

// 段 1｜时标倒退：校时/时基重置的直接后果，必须判非法，不能算成 0 静默
IF tNow < tLastEvent THEN
    bBad := TRUE;
    tQuiet := T#0s;
    bQuiet := FALSE;
    RETURN;
END_IF;

// 段 2｜实际静默时长
tQuiet := tNow - tLastEvent;

// 段 3｜判定（要求时长为 0 或负值视为不设要求）
IF tReqQuiet <= T#0s THEN
    bQuiet := TRUE;
ELSIF tQuiet >= tReqQuiet THEN
    bQuiet := TRUE;
ELSE
    bQuiet := FALSE;
END_IF;

FC_DL_SimQuietWindowJudge := TRUE;
END_FUNCTION
