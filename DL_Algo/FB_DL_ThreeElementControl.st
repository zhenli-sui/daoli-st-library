(*==============================================================================
 * 组件名称 (Component)  : FB_DL_ThreeElementControl
 * 类型 (Type)           : FB（含状态）
 * 目录 (Category)       : DL_Algo
 * 功能 (Function)       : 汽包/水箱三冲量给水控制（液位 PI + 蒸汽流量前馈 + 给水流量
 *                         反馈修正），抑制“虚假液位”导致的给水误动
 * 溯源 (Origin)         : 原创实现（clean-room）
 * 参考 (Reference)      : 公开控制方案 three-element drum level control（锅炉给水
 *                         三冲量控制的教科书结构：前馈系数×蒸汽流量 + PI(液位偏差) −
 *                         给水流量反馈增益）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS / TwinCAT / 汇川 —— 纯 LREAL + fTsS，不依赖平台时钟
 * 接口约定 (Contract)   : 输出钳位到 [fOutMin,fOutMax]；钳位时积分停止累加（抗饱和），
 *                         本件与存量 PID 抗饱和口径一致；bReset 清积分
 * 轮次 (Round)          : C-PORT-R120 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
FUNCTION_BLOCK FB_DL_ThreeElementControl
VAR_INPUT
    bReset     : BOOL;
    bEnable    : BOOL;
    fLevel     : LREAL;     (* 液位测量 *)
    fLevelSp   : LREAL;     (* 液位设定 *)
    fSteamFlow : LREAL;     (* 蒸汽流量（前馈） *)
    fFeedFlow  : LREAL;     (* 给水流量（反馈修正） *)
    fKp        : LREAL;     (* 液位比例增益 *)
    fKi        : LREAL;     (* 液位积分增益 [1/s] *)
    fFfGain    : LREAL;     (* 蒸汽流量前馈系数，典型 1.0 *)
    fFbGain    : LREAL;     (* 给水流量反馈系数，典型 0.3 *)
    fOutMin    : LREAL;
    fOutMax    : LREAL;
    fTsS       : LREAL;
END_VAR
VAR_OUTPUT
    fOut       : LREAL;     (* 给水需求 *)
    fIntegral  : LREAL;     (* 积分项（诊断） *)
    bSatHi     : BOOL;
    bSatLo     : BOOL;
END_VAR
VAR
    fErr : LREAL;
    fTs  : LREAL;
    fRaw : LREAL;
END_VAR

IF bReset THEN
    fIntegral := 0.0;
    fOut := 0.0;
    bSatHi := FALSE;
    bSatLo := FALSE;
    RETURN;
END_IF;

IF NOT bEnable THEN
    fOut := fIntegral;
    RETURN;
END_IF;

fTs := fTsS;
IF fTs <= 0.0 THEN
    fTs := 0.001;
END_IF;

fErr := fLevelSp - fLevel;

(* 积分在输出饱和方向停止累加（条件积分抗饱和） *)
IF NOT ((bSatHi AND (fErr > 0.0)) OR (bSatLo AND (fErr < 0.0))) THEN
    fIntegral := fIntegral + fKi * fErr * fTs;
END_IF;

fRaw := fFfGain * fSteamFlow + fKp * fErr + fIntegral - fFbGain * fFeedFlow;

bSatHi := FALSE;
bSatLo := FALSE;
IF fRaw > fOutMax THEN
    fRaw := fOutMax;
    bSatHi := TRUE;
ELSIF fRaw < fOutMin THEN
    fRaw := fOutMin;
    bSatLo := TRUE;
END_IF;

fOut := fRaw;
END_FUNCTION_BLOCK
