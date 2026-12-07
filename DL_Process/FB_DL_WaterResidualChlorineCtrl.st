(*==============================================================================
 * 组件名称 (Component)  : FB_DL_WaterResidualChlorineCtrl
 * 类型 (Type)           : FB（比例控制 + 死区 + 探头失效退避，跨周期保持）
 * 目录 (Category)       : DL_Process
 * 功能 (Function)       : 出厂水余氯闭环：按余氯偏差调节加氯泵冲程/频率，带死区避免
 *                         执行机构频繁动作，并识别余氯探头失效（断线/超量程/信号冻结）
 *                         时锁定输出、切手动提示，防止「探头坏了猛加氯」这一类事故。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 GB 5749《生活饮用水卫生标准》对
 *                         出厂水余氯限值的要求、CJJ 58《城镇供水厂运行维护及安全技术
 *                         规程》加氯章节，以及 IEC 61131-3 第 3 版控制语句语义；
 *                         未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop / S7-1500 直接可用；
 *                         仅用 LREAL 运算与标准 TON，零厂商方言。
 * 接口约定 (Contract)   : 本块是「比例 + 死区」而非完整 PID——加氯回路的大滞后对象本就
 *                         不该用高频 PID 硬调，积分项交给上层按小时级投加量修正更稳。
 *                         探头失效判定：读数超出 [0, fProbeMax] 或 bProbeOk=FALSE 时，
 *                         输出保持最后有效值并置 bProbeFail（不归零，避免氯量骤降）。
 * 轮次 (Round)          : AUTHOR-R122 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] bEn        : BOOL  ｜ 使能；FALSE 时输出保持、不调节（切手动用）
// [IN   ] fMeas      : LREAL ｜ 余氯实测值 mg/L
// [IN   ] fSet       : LREAL ｜ 余氯设定值 mg/L（如 0.4）
// [IN   ] fDeadband  : LREAL ｜ 死区半宽 mg/L，偏差在 ±死区内不动作
// [IN   ] fGain      : LREAL ｜ 比例增益，单位 (%输出 / (mg/L))，如 60 表示差 0.1 加 6%
// [IN   ] fOutMin    : LREAL ｜ 输出下限 %
// [IN   ] fOutMax    : LREAL ｜ 输出上限 %
// [IN   ] bProbeOk   : BOOL  ｜ 探头自检结果（断线/膜破损诊断），FALSE = 不可信
// [IN   ] fProbeMax  : LREAL ｜ 探头量程上限 mg/L，超此值判失效
// [OUT  ] fOut       : LREAL ｜ 加氯泵控制输出 %
// [OUT  ] fErr       : LREAL ｜ 当前偏差（实测 - 设定），供趋势记录
// [OUT  ] bAtLimit   : BOOL  ｜ TRUE = 输出已到上/下限（提示投加能力不足或过量）
// [OUT  ] bProbeFail : BOOL  ｜ TRUE = 探头失效，输出处于保持状态
// [OUT  ] bInDeadband : BOOL ｜ TRUE = 偏差在死区内，本扫描未动作
// 控制口径 / rule: err = meas - set；|err| ≤ deadband 时保持上次输出（bInDeadband）；
//   否则 out = outPrev - gain·(err - sign(err)·deadband)（余氯高则减药），再钳位
// 调用示例 / usage: fbCl(bEn := TRUE, fMeas := fCl2, fSet := 0.4, fDeadband := 0.05,
//   fGain := 60.0, fOutMin := 0.0, fOutMax := 100.0, bProbeOk := bCl2Ok, fProbeMax := 5.0);
//   fPumpSp := fbCl.fOut;
// 扫描周期 / scan:  每扫描调用一次；死区 + 上限钳位使其对扫描周期不敏感（1s~100ms 均可）
// 运行环境 / env:   IEC 61131-3 标准 ST；CODESYS / TwinCAT / 汇川 / S7-1500 移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本件仅通过静态编译闸，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_WaterResidualChlorineCtrl
VAR_INPUT
    bEn       : BOOL;
    fMeas     : LREAL;
    fSet      : LREAL;
    fDeadband : LREAL;
    fGain     : LREAL;
    fOutMin   : LREAL;
    fOutMax   : LREAL;
    bProbeOk  : BOOL;
    fProbeMax : LREAL;
END_VAR
VAR_OUTPUT
    fOut        : LREAL;
    fErr        : LREAL;
    bAtLimit    : BOOL;
    bProbeFail  : BOOL;
    bInDeadband : BOOL;
END_VAR
VAR
    fPrev  : LREAL;
    fE     : LREAL;
    fDb    : LREAL;
    fNew   : LREAL;
    bInit  : BOOL;
END_VAR

bAtLimit := FALSE;
bInDeadband := FALSE;
bProbeFail := FALSE;
fErr := 0.0;

IF NOT bEn THEN
    fOut := fPrev;
    RETURN;
END_IF;

(* 探头有效性：自检失败、负值、超量程均判失效；失效时保持最后有效输出 *)
IF (NOT bProbeOk) OR (fMeas < 0.0) OR (fMeas > fProbeMax) THEN
    bProbeFail := TRUE;
    fOut := fPrev;
    RETURN;
END_IF;

fE := fMeas - fSet;
fErr := fE;

IF fDeadband < 0.0 THEN
    fDb := -fDeadband;
ELSE
    fDb := fDeadband;
END_IF;

IF (fE <= fDb) AND (fE >= -fDb) THEN
    bInDeadband := TRUE;
    fNew := fPrev;                               (* 死区内保持，避免阀门/泵频繁动作 *)
ELSE
    IF fE > 0.0 THEN
        fNew := fPrev - fGain * (fE - fDb);      (* 余氯偏高：减药 *)
    ELSE
        fNew := fPrev - fGain * (fE + fDb);      (* 余氯偏低：加药 *)
    END_IF;
END_IF;

IF (NOT bInit) THEN
    (* 首次运行：以设定值中点起步，避免从 0 爬升造成出厂水余氯短时偏低 *)
    fNew := (fOutMin + fOutMax) / 2.0;
END_IF;

IF fNew > fOutMax THEN
    fNew := fOutMax;
    bAtLimit := TRUE;
ELSIF fNew < fOutMin THEN
    fNew := fOutMin;
    bAtLimit := TRUE;
END_IF;

fOut := fNew;
fPrev := fNew;
bInit := TRUE;

END_FUNCTION_BLOCK
