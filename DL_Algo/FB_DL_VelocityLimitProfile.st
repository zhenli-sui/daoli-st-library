(*==============================================================================
 * 组件名称 (Component)  : FB_DL_VelocityLimitProfile
 * 类型 (Type)           : FB（含状态）
 * 目录 (Category)       : DL_Algo
 * 功能 (Function)       : 带加速度限制的速度规划（S 型前段的梯形速度曲线），把阶跃目标
 *                         变成可执行的斜坡设定，用于液压/变频启停冲击抑制
 * 溯源 (Origin)         : 原创实现（clean-room）
 * 参考 (Reference)      : 公开算法 trapezoidal velocity profile / accel-limited ramp
 *                         （运动控制标准规划方法）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS / TwinCAT / 汇川 —— 纯 LREAL + fTsS，与运动库无关
 * 接口约定 (Contract)   : 加速度取 fAccMax；速度上限 fVmax 同时钳制给定；bDone 表示
 *                         已到达目标且速度为 0；bReset 立即跳到目标并清状态（急停用）
 * 轮次 (Round)          : C-PORT-R120 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
FUNCTION_BLOCK FB_DL_VelocityLimitProfile
VAR_INPUT
    bReset  : BOOL;
    bEnable : BOOL;
    fTarget : LREAL;        (* 目标值 *)
    fVmax   : LREAL;        (* 速度上限 [单位/s] *)
    fAccMax : LREAL;        (* 加速度上限 [单位/s²] *)
    fTsS    : LREAL;
END_VAR
VAR_OUTPUT
    fOut    : LREAL;        (* 规划输出 *)
    fVel    : LREAL;        (* 当前速度 *)
    bDone   : BOOL;
END_VAR
VAR
    fTs  : LREAL;
    fDv  : LREAL;
    fErr : LREAL;
    fVp  : LREAL;
    fVm  : LREAL;
END_VAR

IF bReset THEN
    fOut := fTarget;
    fVel := 0.0;
    bDone := TRUE;
    RETURN;
END_IF;

IF NOT bEnable THEN
    bDone := FALSE;
    RETURN;                  (* 停用保持当前输出 *)
END_IF;

fTs := fTsS;
IF fTs <= 0.0 THEN
    fTs := 0.001;
END_IF;

fVm := ABS(fVmax);
fErr := fTarget - fOut;

(* 允许的最大速度增量：受加速度、以及剩余距离（防过冲，按 0.5·v²/a 折算）双约束 *)
fDv := ABS(fAccMax) * fTs;
IF fDv <= 0.0 THEN
    fDv := 0.0;
END_IF;

fVp := SQRT(MAX(0.0, 2.0 * ABS(fAccMax) * ABS(fErr)));
IF fVp > fVm THEN
    fVp := fVm;
END_IF;

IF fErr >= 0.0 THEN
    IF fVel < 0.0 THEN
        fVel := fVel + fDv;
        IF fVel > 0.0 THEN
            fVel := 0.0;
        END_IF;
    END_IF;
    fVel := fVel + fDv;
    IF fVel > fVp THEN
        fVel := fVp;
    END_IF;
    fOut := fOut + fVel * fTs;
    IF fOut > fTarget THEN
        fOut := fTarget;
        fVel := 0.0;
    END_IF;
ELSE
    IF fVel > 0.0 THEN
        fVel := fVel - fDv;
        IF fVel < 0.0 THEN
            fVel := 0.0;
        END_IF;
    END_IF;
    fVel := fVel - fDv;
    IF fVel < -fVp THEN
        fVel := -fVp;
    END_IF;
    fOut := fOut + fVel * fTs;
    IF fOut < fTarget THEN
        fOut := fTarget;
        fVel := 0.0;
    END_IF;
END_IF;

bDone := (ABS(fTarget - fOut) < 1.0E-9) AND (ABS(fVel) < 1.0E-9);
END_FUNCTION_BLOCK
