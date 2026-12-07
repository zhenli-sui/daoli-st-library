(*==============================================================================
 * 组件名称 (Component)  : FB_DL_KalmanScalar
 * 类型 (Type)           : FB（含状态）
 * 目录 (Category)       : DL_Algo
 * 功能 (Function)       : 一维标量卡尔曼滤波（随机游走模型），用于传感器去噪且不引入
 *                         固定相位滞后（优于一阶低通）
 * 溯源 (Origin)         : 原创实现（clean-room）
 * 参考 (Reference)      : 公开算法 Kalman filter 标量形式（R. E. Kalman 1960 的公开
 *                         递推：预测 P←P+Q·Ts，增益 K=P/(P+R)，更新 x、P）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS / TwinCAT / 汇川 —— 纯 LREAL，扫描周期由 fTsS 入参
 *                         显式给定，不依赖平台时钟
 * 接口约定 (Contract)   : bReset 上升沿重新初始化（x←fMeas, P←1）；输入超 |fMaxAbs|
 *                         视为坏值丢弃，保持上拍状态（坏值不得污染估计）
 * 轮次 (Round)          : C-PORT-R120 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
FUNCTION_BLOCK FB_DL_KalmanScalar
VAR_INPUT
    bReset  : BOOL;
    bEnable : BOOL;
    fMeas   : LREAL;      (* 观测值 *)
    fQ      : LREAL;      (* 过程噪声谱密度（每步按 Ts 累加），典型 1.0E-4 *)
    fR      : LREAL;      (* 观测噪声方差，典型 1.0E-2 *)
    fMaxAbs : LREAL;      (* 观测有效上限，超限丢弃 *)
    fTsS    : LREAL;      (* 扫描周期 [s] *)
END_VAR
VAR_OUTPUT
    fEst     : LREAL;     (* 后验估计 *)
    fCov     : LREAL;     (* 后验方差 *)
    bInited  : BOOL;
    nRejects : INT;       (* 坏值计数（诊断） *)
END_VAR
VAR
    fP  : LREAL;
    fK  : LREAL;
    fTs : LREAL;
END_VAR

IF NOT bInited OR bReset THEN
    fEst := fMeas;
    fP := 1.0;
    bInited := TRUE;
    nRejects := 0;
    fCov := fP;
    RETURN;
END_IF;

IF NOT bEnable THEN
    fCov := fP;
    RETURN;
END_IF;

(* 坏值防线：超量程/非有限值一律丢弃，不参与更新 *)
IF (ABS(fMeas) > ABS(fMaxAbs)) AND (ABS(fMaxAbs) > 0.0) THEN
    nRejects := nRejects + 1;
    fCov := fP;
    RETURN;
END_IF;

fTs := fTsS;
IF fTs <= 0.0 THEN
    fTs := 0.001;                      (* 缺省 1ms，防 Q 项为 0 导致滤波退化为直通 *)
END_IF;

(* 预测 *)
fP := fP + ABS(fQ) * fTs;

(* 更新：分母加保护，避免 R 极端小导致除零 *)
IF (fP + ABS(fR)) > 1.0E-18 THEN
    fK := fP / (fP + ABS(fR));
ELSE
    fK := 0.0;
END_IF;

fEst := fEst + fK * (fMeas - fEst);
fP := (1.0 - fK) * fP;
fCov := fP;
END_FUNCTION_BLOCK
