(*==============================================================================
 * 组件名称 (Component)  : FB_DL_MassFlowCompensator
 * 类型 (Type)           : FB（含状态）
 * 目录 (Category)       : DL_Algo
 * 功能 (Function)       : 体积流量→标况质量流量换算（温压补偿），用于气体计量、燃烧
 *                         配比、压缩空气能耗核算
 * 溯源 (Origin)         : 原创实现（clean-room）
 * 参考 (Reference)      : 公开公式 理想气体状态方程 ρ=ρN·(p/pN)·(TN/T)（质量守恒
 *                         qm=qv·ρ）；温标统一用 K
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS / TwinCAT / 汇川 —— 纯 LREAL
 * 接口约定 (Contract)   : 压力/温度低于下限或非正时冻结上一拍输出并置 bErr（防除零与
 *                         负密度）；温度入参单位须为 K，摄氏输入由调用方先行换算
 * 轮次 (Round)          : C-PORT-R120 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
FUNCTION_BLOCK FB_DL_MassFlowCompensator
VAR_INPUT
    bReset    : BOOL;
    bEnable   : BOOL;
    fQv       : LREAL;      (* 实测体积流量（工况） *)
    fPress    : LREAL;      (* 实测绝对压力 [kPa] *)
    fTempK    : LREAL;      (* 实测绝对温度 [K] *)
    fPressN   : LREAL;      (* 标况压力 [kPa]，典型 101.325 *)
    fTempN    : LREAL;      (* 标况温度 [K]，典型 293.15 *)
    fRhoN     : LREAL;      (* 标况密度 [kg/m³] *)
    fPressMin : LREAL;      (* 压力有效下限 [kPa] *)
    fTempMin  : LREAL;      (* 温度有效下限 [K] *)
END_VAR
VAR_OUTPUT
    fQm    : LREAL;         (* 质量流量 [kg/h 或 kg/s，与 fQv 同时间基] *)
    fRho   : LREAL;         (* 折算密度 *)
    bErr   : BOOL;
END_VAR
VAR
    fRhoCalc : LREAL;
END_VAR

IF bReset THEN
    fQm := 0.0;
    fRho := 0.0;
    bErr := FALSE;
    RETURN;
END_IF;

bErr := FALSE;
IF (NOT bEnable) OR (fTempK < fTempMin) OR (fPress < fPressMin)
   OR (fPressN <= 0.0) OR (fTempN <= 0.0) OR (fTempK <= 0.0) THEN
    bErr := TRUE;                 (* 保持上一拍 fQm，不产生跳变 *)
    RETURN;
END_IF;

fRhoCalc := fRhoN * (fPress / fPressN) * (fTempN / fTempK);
fRho := fRhoCalc;
fQm := fQv * fRhoCalc;
END_FUNCTION_BLOCK
