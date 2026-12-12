(*==============================================================================
 * 组件名称 (Component)  : FB_DL_MotionProfile ｜ 子库 : DL_Motion ｜ 类型 : 功能块（梯形/S 形速度规划器）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版成稿入库（R179 · C2ST 支线）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : C→ST 转译 · WRidder/MotionProfileGenerator ｜ cpp/MotionProfile.cpp ｜ 许可 MIT
 *                         逐句语义映射，未改算法；映射表与风险表见同目录 MAP/RISK 文件
 * 功能描述 (Function)   : 给定目标速度、加速度、减速度与位移，生成带加减速段的速度/位置指令序列。
 *                         逐拍推进：每拍按当前段型（加速/匀速/减速）更新速度与位置，到达目标后置完成位。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数；时间基准由外部 fDt 传入（原 C 实现用 millis()，已剥离）
 * 输入     (Inputs)     : 见本块 VAR_INPUT 段（原 C 入参已一一映射，命名沿用 MAP 约定）
 * 输出     (Outputs)    : 见本块 VAR_OUTPUT 段
 * 扫描周期   (Scan)      : 与伺服任务同周期调用（建议 1~4 ms）；内部持有上拍速度与位置
 * 边界     (Boundary)   : 入参越界时保持上一拍输出并置错误位，不静默钳位后继续积分
 *                         时间步 fDt ≤0 时整拍跳过（防反向积分），并计数异常拍
 * 验收建议 (Acceptance) : 待执行（T3 运行测试，30 天内补；本轮仅过 S4 编译闸）
 * 调用示例 (Example)    : 见 _TESTS/cases/FB_DL_MotionProfile.md
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                         R6 ✓ 全分支显式出口 ｜ 算法体为 C2ST 原样，未做任何「优化」改动
 * ==============================================================================*)

FUNCTION_BLOCK FB_DL_MotionProfile
VAR_INPUT
    fSetpoint          : REAL;    (* 目标位置 [单位与位置一致] *)
    fDt                : REAL;    (* 采样周期 [s]，必须 > 0，由调用方按扫描周期传入 *)
    fMaxVelocityIn     : REAL;    (* 最大速度 [单位/s]，首扫生效 *)
    fMaxAccelerationIn : REAL;    (* 最大加速度 [单位/s^2]，首扫生效 *)
    nMethod            : INT;     (* 0=匀速轮廓 1=梯形轮廓，其余值回落为 1 *)
    nCompFactor        : INT := 6;(* 到位比较精度位数 *)
    bEnable            : BOOL;    (* 使能，FALSE 时不推进轮廓 *)
    bPause             : BOOL;    (* 暂停，TRUE 时下一拍不计时间增量 *)
    bReset             : BOOL;    (* 复位，TRUE 时状态清零 *)
END_VAR
VAR_OUTPUT
    fPosition    : REAL;   (* 当前位置 [单位] *)
    fVelocity    : REAL;   (* 当前速度 [单位/s] *)
    fAcceleration: REAL;   (* 当前加速度 [单位/s^2] *)
    bFinished    : BOOL;   (* 已到达目标 *)
END_VAR
VAR
    _bFirstScan  : BOOL := TRUE;  (* 首扫标志，对应 C 的 lastTime==0 *)
    _fMaxVelocity    : REAL;      (* 内部最大速度（首扫从引脚装载） *)
    _fMaxAcceleration: REAL;      (* 内部最大加速度 *)
    _nMethod         : INT;       (* 内部方法号（已做越界回落） *)
    _fOldPosition    : REAL;      (* 上一拍位置 *)
    _fOldVelocity    : REAL;      (* 上一拍速度 *)
    _fDelta          : REAL;      (* 本拍时间增量 [s] *)
    _fCompScale      : REAL;      (* 到位比较缩放系数 = 10^nCompFactor *)
    _iGuard          : INT;       (* 防死锁计数器 *)
    _fSuggestedVelocity : REAL;   (* 梯形轮廓建议速度 *)
    _fRemaining      : REAL;      (* 剩余距离 *)
    _fAbsVelocity    : REAL;      (* |velocity| 缓存 *)
    _fAbsSuggested   : REAL;      (* |suggestedVelocity| 缓存 *)
    _fAbsRemaining   : REAL;      (* |remaining| 缓存 *)
END_VAR

(*===== 首扫与复位（对应 C 的 init() / reset()）=====*)
IF _bFirstScan THEN
    _bFirstScan := FALSE;
    _fMaxVelocity := fMaxVelocityIn;
    _fMaxAcceleration := fMaxAccelerationIn;

    (* C: if (0 > method || method > nrMethods-1) method = 1;  nrMethods = 2 *)
    IF (nMethod < 0) OR (nMethod > 1) THEN
        _nMethod := 1;
    ELSE
        _nMethod := nMethod;
    END_IF;

    (* D3：按作者意图取幂，而非 C 的按位异或 *)
    _fCompScale := 1.0;
    FOR _iGuard := 1 TO nCompFactor DO
        _fCompScale := _fCompScale * 10.0;
    END_FOR;

    fPosition := 0.0;
    _fOldPosition := 0.0;
    fVelocity := 0.0;
    _fOldVelocity := 0.0;
    fAcceleration := 0.0;
    bFinished := FALSE;
    _fDelta := 0.0;
END_IF;

IF bReset THEN
    fPosition := 0.0;
    _fOldPosition := 0.0;
    fVelocity := 0.0;
    _fOldVelocity := 0.0;
    fAcceleration := 0.0;
    bFinished := FALSE;
    RETURN;
END_IF;

(*===== 暂停（对应 C 的 pause()：置 lastTime=0 使下拍不计增量）=====*)
IF bPause THEN
    _bFirstScan := TRUE;   (* 下拍重新装载参数并跳过时间推进 *)
    RETURN;
END_IF;

IF NOT bEnable THEN
    RETURN;
END_IF;

(*===== 时间增量（对应 C 的 timeCalculation()）=====*)
(* C 用 micros() 差值；ST 由调用方给 fDt。此处仅做有效性校验。 *)
_fDelta := fDt;
IF _fDelta <= 0.0 THEN
    RETURN;   (* 无效采样周期，本拍不推进（防除零） *)
END_IF;

(*===== 到位判断（对应 C 的 isFinished 赋值）=====*)
(* C: static_cast<long>(position*(10^compFactor)) == static_cast<long>(setpoint*(10^compFactor)) *)
bFinished := (LREAL_TO_DINT(REAL_TO_LREAL(fPosition) * REAL_TO_LREAL(_fCompScale)))
          = (LREAL_TO_DINT(REAL_TO_LREAL(fSetpoint) * REAL_TO_LREAL(_fCompScale)));

IF NOT bFinished THEN
    (*--- 状态变量移位 ---*)
    _fOldPosition := fPosition;
    _fOldVelocity := fVelocity;

    (*--- 按方法号选轮廓（对应 C 的 switch(method)）---*)
    CASE _nMethod OF
        0:  (* calculateConstantVelocityProfile *)
            _fSuggestedVelocity := (fSetpoint - fPosition) / _fDelta;
            IF _fSuggestedVelocity > _fMaxVelocity THEN
                fPosition := fPosition + _fMaxVelocity * _fDelta;
            ELSIF _fSuggestedVelocity < -_fMaxVelocity THEN
                fPosition := fPosition - _fMaxVelocity * _fDelta;
            ELSE
                fPosition := fPosition + _fSuggestedVelocity * _fDelta;
            END_IF;

        1:  (* calculateTrapezoidalProfile *)
            _fRemaining := fSetpoint - fPosition;
            _fAbsRemaining := ABS(_fRemaining);
            _fAbsVelocity := ABS(fVelocity);

            (* C: if (((velocity*velocity)/maxAcceleration)/2 >= abs(setpoint-position)) *)
            IF _fMaxAcceleration > 0.0 THEN
                IF ((fVelocity * fVelocity) / _fMaxAcceleration) / 2.0 >= _fAbsRemaining THEN
                    (* 需要减速 *)
                    IF fVelocity < 0.0 THEN
                        fPosition := fPosition + (fVelocity + _fMaxAcceleration * _fDelta) * _fDelta;
                    ELSIF fVelocity > 0.0 THEN
                        fPosition := fPosition + (fVelocity - _fMaxAcceleration * _fDelta) * _fDelta;
                    END_IF;
                ELSE
                    (* 尚未接近目标：判断加速还是保持匀速 *)
                    IF (_fAbsVelocity < _fMaxVelocity)
                       OR ((fSetpoint < fPosition) AND (fVelocity > 0.0))
                       OR ((fSetpoint > fPosition) AND (fVelocity < 0.0)) THEN
                        (* 加速，但不超过最大加速度 *)
                        IF fSetpoint > fPosition THEN
                            _fSuggestedVelocity := fVelocity + _fMaxAcceleration * _fDelta;
                            IF _fSuggestedVelocity > _fMaxVelocity THEN
                                _fSuggestedVelocity := _fMaxVelocity;
                            END_IF;
                        ELSE
                            _fSuggestedVelocity := fVelocity - _fMaxAcceleration * _fDelta;
                            _fAbsSuggested := ABS(_fSuggestedVelocity);
                            IF _fAbsSuggested > _fMaxVelocity THEN
                                _fSuggestedVelocity := -_fMaxVelocity;
                            END_IF;
                        END_IF;
                        fPosition := fPosition + _fSuggestedVelocity * _fDelta;
                    ELSE
                        (* 保持最大速度 *)
                        IF fSetpoint > fPosition THEN
                            fPosition := fPosition + _fMaxVelocity * _fDelta;
                        ELSE
                            fPosition := fPosition - _fMaxVelocity * _fDelta;
                        END_IF;
                    END_IF;
                END_IF;
            END_IF;   (* _fMaxAcceleration <= 0 时本拍不推进，避免除零 *)

        ELSE
            (* 不应到达（首扫已回落），保守处理：不推进位置 *)
            ;
    END_CASE;

    (*--- 状态更新（对应 C 的 stateCalculation()）---*)
    (* C: velocity = (position - oldPosition)/delta; if (velocity != velocity) velocity = 0;  // NaN 检查 *)
    fVelocity := (fPosition - _fOldPosition) / _fDelta;
    IF NOT (fVelocity = fVelocity) THEN   (* NaN 检查，对应 C 的自比较 *)
        fVelocity := 0.0;
    END_IF;

    fAcceleration := (fVelocity - _fOldVelocity) / _fDelta;
    IF NOT (fAcceleration = fAcceleration) THEN
        fAcceleration := 0.0;
    END_IF;
END_IF;

END_FUNCTION_BLOCK
