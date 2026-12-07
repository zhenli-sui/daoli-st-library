(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PharmaBioVirusHoldTime
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·生物制药上游（病毒灭活）
 * 功能 (Function)       :
 *   低 pH 病毒灭活的"有效保持时间"折算与达标判定。
 *   ① pH 未达目标上限前的时间**不计入**保持时间：加酸混合阶段 pH 还在下降，
 *      这段时间的灭活效力远低于目标 pH，如实计入会高估灭活效果；
 *      本件对该段时间的处理是"不计入"，并输出 rDisqualifiedMin 便于复核；
 *   ② 温度按 Q10=2.5 折算（每升高 10℃ 效力 ×2.5）：低于 20℃ 会打折，
 *      冬季车间偏冷时同样 60 min 可能不达标，这是现场最常忽略的一条；
 *   ③ 折算只做温度修正，不做 pH 偏离的补偿——pH 偏高属工艺偏差，
 *      不能靠"多放一会儿"换达标，故 pH 超上限直接判不达标。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据《药品生产质量管理规范》
 *                         附录 病毒安全性评价要求、ICH Q5A(R1) 低 pH 灭活工艺
 *                         验证原则；Q10 温度折算按化学动力学惯例（Arrhenius 近似）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；EXPT 运算
 * 接口约定 (Contract)   : rReqMin>0；rPhMax>0；rTempC 合理区间 −5..60
 * 轮次 (Round)          : AUTHOR-R142 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN ] rHoldMin   : REAL ｜ pH 达标后实际保持时间 min
// [IN ] rPreAcidMin: REAL ｜ 加酸至 pH 达标前的耗时 min（不计入，仅记录）
// [IN ] rTempC     : REAL ｜ 保持期间平均温度 ℃
// [IN ] rPh        : REAL ｜ 保持期间实测 pH
// [IN ] rPhMax     : REAL ｜ 允许的 pH 上限（如 3.60）
// [IN ] rReqMin    : REAL ｜ 规定的最短保持时间 min（如 60）
// [OUT] rEffMin    : REAL ｜ 温度折算后的有效保持时间 min
// [OUT] rFactor    : REAL ｜ 温度效力系数（20℃ 时为 1.0）
// [OUT] rDisqMin   : REAL ｜ 被剔除的加酸段时间 min
// [OUT] bPhOk      : BOOL ｜ pH 是否在允许上限内
// [OUT] bPass      : BOOL ｜ 有效时间达标且 pH 合规
// [OUT] bBad       : BOOL ｜ 入参非法
// [RET] 有效       : BOOL（= NOT bBad）
// 计算口径 / formula: factor=2.5^((T-20)/10)；eff=hold*factor；pass=eff≥req AND pH≤pHmax
// 调用示例 / usage:
//   // 达标后保持 60 min、18℃、pH 3.55、上限 3.60、要求 60 min
//   bOk := FC_DL_PharmaBioVirusHoldTime(rHoldMin := 60.0, rPreAcidMin := 8.0,
//            rTempC := 18.0, rPh := 3.55, rPhMax := 3.60, rReqMin := 60.0,
//            rEffMin => rE, rFactor => rF, rDisqMin => rD, bPhOk => bP,
//            bPass => bG, bBad => bB);
//   // factor=2.5^(-0.2)≈0.833；eff≈50.0 min → 不达标（须延长保持或升温）
// 扫描周期 / scan:  灭活阶段每 10~30 s 评估一次；无状态，可重入
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_PharmaBioVirusHoldTime : BOOL
VAR_INPUT
    rHoldMin    : REAL;
    rPreAcidMin : REAL;
    rTempC      : REAL;
    rPh         : REAL;
    rPhMax      : REAL;
    rReqMin     : REAL;
END_VAR
VAR_OUTPUT
    rEffMin  : REAL;
    rFactor  : REAL;
    rDisqMin : REAL;
    bPhOk    : BOOL;
    bPass    : BOOL;
    bBad     : BOOL;
END_VAR
VAR
    rExpo : REAL;
END_VAR
VAR CONSTANT
    DL_Q10     : REAL := 2.5;
    DL_T_REF   : REAL := 20.0;
    DL_T_SPAN  : REAL := 10.0;
END_VAR

FC_DL_PharmaBioVirusHoldTime := FALSE;
rEffMin := 0.0; rFactor := 1.0; rDisqMin := 0.0;
bPhOk := FALSE; bPass := FALSE; bBad := FALSE;

// 段 1｜入参校验
IF rHoldMin < 0.0 THEN
    bBad := TRUE; RETURN;
END_IF;
IF rPreAcidMin < 0.0 THEN
    bBad := TRUE; RETURN;
END_IF;
IF rReqMin <= 0.0 THEN
    bBad := TRUE; RETURN;
END_IF;
IF rPhMax <= 0.0 THEN
    bBad := TRUE; RETURN;
END_IF;
IF (rTempC < -5.0) OR (rTempC > 60.0) THEN
    bBad := TRUE; RETURN;
END_IF;

// 段 2｜加酸段剔除（如实输出被剔时间，便于批记录说明）
rDisqMin := rPreAcidMin;

// 段 3｜温度折算
rExpo := (rTempC - DL_T_REF) / DL_T_SPAN;
rFactor := EXPT(DL_Q10, rExpo);
rEffMin := rHoldMin * rFactor;

// 段 4｜pH 合规与总判
bPhOk := (rPh <= rPhMax);
IF bPhOk AND (rEffMin >= rReqMin) THEN
    bPass := TRUE;
END_IF;

FC_DL_PharmaBioVirusHoldTime := TRUE;
END_FUNCTION
