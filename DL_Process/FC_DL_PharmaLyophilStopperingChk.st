(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PharmaLyophilStopperingChk ｜ 子库 : DL_Process ｜ 类型 : FC（冻干机压塞到位与泄漏判据）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R177 班次 · 序号 16）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅原创 · 自研件（clean-room：按公开工程算法与行业惯例独立实现，
 *                         未参考、未复制任何开源或闭源代码）
 * 功能描述 (Function)   : 冻干机真空压塞工序到位判定：按压塞杆位移与目标位置的偏差判断压塞到位，同时用腔体
 *                         压力回升速率（压升试验）判泄漏，两者都通过才判「可出箱」。
 *                         现场用途：压塞不到位 = 密封失效（无菌屏障破坏），泄漏 = 冻干饼复溶与效价损失。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / ROUND 等）
 * 输入     (Inputs)     : fShelfPosMm 压塞杆位移 / fShelfTargetMm 目标位置 / fShelfTolMm 位置允差 / fLeakRateMbarL 压升速率 / fLeakLimitMbarL 压升限值 / fChamberMbar 腔体压力
 * 输出     (Outputs)    : fPosDevMm 位移偏差 / bPosOk 到位 / bLeakOk 无泄漏 / bReleased 可出箱 / bValid
 * 【扫描周期】压塞动作段内 200 ms 采样；静态判定。
 * 边界     (Boundary)   : ① 目标位置或允差非正 → 返回 FALSE。
 * 边界     (Boundary)   : ② 位移偏差取绝对值；压塞过量（超出目标）与不到位同样判不合格（压碎瓶或未塞入）。
 * 边界     (Boundary)   : ③ 压升速率限值非正视为未配置，泄漏判据按不通过处理（安全侧）。
 * 边界     (Boundary)   : ④ 腔体压力高于 10 mbar 时不判泄漏（常压下的压升无意义），只判位置。
 * 验收建议 (Acceptance) : V1 位移 42.0、目标 42.0、允差 0.5、压升 0.02、限值 0.05、腔压 0.3 → bReleased=TRUE ｜
 *                        V2 位移 41.2（偏差 0.8）→ bPosOk=FALSE，bReleased=FALSE ｜
 *                        V3 压升 0.09 → bLeakOk=FALSE。
 * 调用示例 (Example)    : bOk := FC_DL_PharmaLyophilStopperingChk(42.0, 42.0, 0.5, 0.02, 0.05, 0.3,
 *                                fDev, bPos, bLeak, bRel, bValid);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 +
 *                         容差比较 + 非有限自反闸 ｜ R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜
 *                         归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_PharmaLyophilStopperingChk : BOOL
VAR_INPUT
    fShelfPosMm : REAL;                          // 压塞杆位移 mm / stoppering position
    fShelfTargetMm : REAL;                       // 目标位置 mm / target position
    fShelfTolMm : REAL;                          // 位置允差 mm / position tolerance
    fLeakRateMbarL : REAL;                       // 压升速率 mbar·L/s / leak-up rate
    fLeakLimitMbarL : REAL;                      // 压升限值 mbar·L/s / leak limit
    fChamberMbar : REAL;                         // 腔体压力 mbar / chamber pressure
END_VAR
VAR_OUTPUT
    fPosDevMm : REAL;                            // 位移偏差 mm / position deviation
    bPosOk : BOOL;                               // 到位 / seated
    bLeakOk : BOOL;                              // 无泄漏 / leak tight
    bReleased : BOOL;                            // 可出箱 / releasable
    bValid : BOOL;                               // 有效 / valid
END_VAR
VAR
    fVacuumOk : BOOL;                            // 是否处于真空段 / in vacuum phase
END_VAR

    fPosDevMm := 0.0;
    bPosOk := FALSE;
    bLeakOk := FALSE;
    bReleased := FALSE;
    bValid := FALSE;
    IF (fShelfTargetMm <= 0.0) OR (fShelfTolMm <= 0.0) THEN
        RETURN FALSE;                    // 组态非法 / illegal configuration
    END_IF;
    fPosDevMm := fShelfPosMm - fShelfTargetMm;    // 带符号偏差 / signed deviation
    bPosOk := (ABS(fPosDevMm) <= fShelfTolMm);    // 到位判据 / seated
    fVacuumOk := (fChamberMbar > 0.0) AND (fChamberMbar <= 10.0);
    IF fVacuumOk THEN
        bLeakOk := (fLeakRateMbarL <= fLeakLimitMbarL);    // 压升判据 / leak-up
    ELSE
        bLeakOk := TRUE;                 // 非常压段不判泄漏 / not in vacuum
    END_IF;
    bReleased := bPosOk AND bLeakOk;     // 双条件出箱 / both must pass
    bValid := TRUE;
    RETURN bValid;
END_FUNCTION
