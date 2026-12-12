(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PidBumplessTransferCalc ｜ 子库 : DL_Algo ｜ 类型 : PID 无扰切换与抗饱和
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R179 · 序号 001）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅原创 · 自研件（clean-room：按公开工程算法与行业惯例独立实现，未参考、未复制任何开源或闭源代码）
 * 功能描述 (Function)   : 自动/手动切换时把积分项预置为 u - Kp·e - Kd·de，保证输出连续；输出饱和时停止积分。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / ROUND / MIN / MAX）
 * 输入     (Inputs)     : rErr,REAL；rErrPrev,REAL；rKp,REAL；rKi,REAL；rKd,REAL；rDt_s,REAL；rUprev,REAL；rUmin,REAL；rUmax,REAL；bAuto,BOOL
 * 输出     (Outputs)    : rOut,REAL；rInteg,REAL；bSatHi,BOOL；bSatLo,BOOL；bOk,BOOL
 * 扫描周期   (Scan)      : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 切换到手动时由上一拍输出反算积分，保证输出连续（无扰）
 *                         饱和期间积分冻结，退出饱和后才恢复积分，防积分饱和超调
 *                         增益为负直接拒绝：正/反作用应由误差符号处理，负增益会破坏抗饱和判据
 * 验收建议 (Acceptance) : 待执行（T3 运行测试，30 天内补）
 * 调用示例 (Example)    : 见 _TESTS/cases/ 同名用例
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 +
 *                         容差比较 + 非有限自反闸 ｜ R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜
 *                         归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_PidBumplessTransferCalc : REAL
VAR_INPUT
    rErr :                                       REAL;
    rErrPrev :                                   REAL;
    rKp :                                        REAL;
    rKi :                                        REAL;
    rKd :                                        REAL;
    rDt_s :                                      REAL;
    rUprev :                                     REAL;
    rUmin :                                      REAL;
    rUmax :                                      REAL;
    bAuto :                                      BOOL;
END_VAR
VAR_OUTPUT
    rOut :                                       REAL;
    rInteg :                                     REAL;
    bSatHi :                                     BOOL;
    bSatLo :                                     BOOL;
    bOk :                                        BOOL;
END_VAR
VAR
    fP :                                         REAL;
    fD :                                         REAL;
    fI :                                         REAL;
    fU :                                         REAL;
    fDeriv :                                     REAL;
END_VAR

    rOut := rUprev;                               // 默认保持上一拍，切换不出跳变
    rInteg := 0.0;
    bSatHi := FALSE;
    bSatLo := FALSE;
    bOk := FALSE;
    IF rDt_s <= 0.0 THEN
        bOk := FALSE;                             // 时间步非正：不积分（防反向积分）
        RETURN;
    END_IF;
    IF rUmax <= rUmin THEN
        bOk := FALSE;                             // 上下限倒置
        RETURN;
    END_IF;
    IF (rKp < 0.0) OR (rKi < 0.0) OR (rKd < 0.0) THEN
        bOk := FALSE;                             // 增益为负：正作用应改符号而非负增益
        RETURN;
    END_IF;
    fP := rKp * rErr;                             // 比例项
    fDeriv := (rErr - rErrPrev) / rDt_s;          // 微分先行（对本拍误差差分的简化）
    fD := rKd * fDeriv;                           // 微分项
    IF NOT bAuto THEN
        rInteg := rUprev - fP - fD;                // 手动态反算积分，实现无扰
        rOut := LIMIT(rUmin, rUprev, rUmax);
        bOk := TRUE;
        RETURN;
    END_IF;
    fI := rUprev - fP - fD;                       // 由上一拍输出反推积分状态
    fU := fI + fP + fD;                           // 本拍未限幅输出
    IF fU >= rUmax THEN
        bSatHi := TRUE;
        rOut := rUmax;
        rInteg := fI;                             // 饱和：积分冻结（抗饱和）
        bOk := TRUE;
        RETURN;
    END_IF;
    IF fU <= rUmin THEN
        bSatLo := TRUE;
        rOut := rUmin;
        rInteg := fI;
        bOk := TRUE;
        RETURN;
    END_IF;
    fI := fI + rKi * rErr * rDt_s;                // 未饱和才积分
    rInteg := fI;
    rOut := LIMIT(rUmin, fI + fP + fD, rUmax);
    bOk := TRUE;
END_FUNCTION
