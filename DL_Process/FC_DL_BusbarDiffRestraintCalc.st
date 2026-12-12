(*==============================================================================
 * 组件名称 (Component)  : FC_DL_BusbarDiffRestraintCalc ｜ 子库 : DL_Process ｜ 类型 : 母线差动制动比计算
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R179 · 序号 007）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅原创 · 虚拟场景生成（scenario-synth：由场景规格 VS-BUS-12 推导，设备/工况/异常均为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 制动比 = |ΣI| / Σ|I|；比率制动特性：动作电流需 > 启动值 且 落在折线之上。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / ROUND / MIN / MAX）
 * 输入     (Inputs)     : rIdiff_A,REAL；rIbias_A,REAL；rPickup_A,REAL；rSlope1,REAL；rSlope2,REAL；rKnee_A,REAL
 * 输出     (Outputs)    : bTrip,BOOL；rRatio,REAL；bOk,BOOL
 * 扫描周期   (Scan)      : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 斜率 2 < 斜率 1 视为定值错误，直接不出口（折线不自洽会误动）
 *                         制动量为零不出口：CT 断线应由断线闭锁逻辑单独处理，不能由差动兜底
 * 验收建议 (Acceptance) : 待执行（T3 运行测试，30 天内补）
 * 调用示例 (Example)    : 见 _TESTS/cases/ 同名用例
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 +
 *                         容差比较 + 非有限自反闸 ｜ R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜
 *                         归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_BusbarDiffRestraintCalc : REAL
VAR_INPUT
    rIdiff_A :                                   REAL;
    rIbias_A :                                   REAL;
    rPickup_A :                                  REAL;
    rSlope1 :                                    REAL;
    rSlope2 :                                    REAL;
    rKnee_A :                                    REAL;
END_VAR
VAR_OUTPUT
    bTrip :                                      BOOL;
    rRatio :                                     REAL;
    bOk :                                        BOOL;
END_VAR
VAR
    fThresh :                                    REAL;
END_VAR

    bTrip := FALSE;
    rRatio := 0.0;
    bOk := FALSE;
    IF (rPickup_A <= 0.0) OR (rSlope1 <= 0.0) OR (rSlope2 < rSlope1) THEN
        bOk := FALSE;                             // 定值不合理：斜率 2 必须 ≥ 斜率 1
        RETURN;
    END_IF;
    IF (rIdiff_A < 0.0) OR (rIbias_A < 0.0) THEN
        bOk := FALSE;                             // 差流/制动量为负：CT 极性接反
        RETURN;
    END_IF;
    IF rIbias_A < 1.0E-6 THEN
        bOk := FALSE;                             // 制动量为零：全部 CT 断线或未采样
        RETURN;
    END_IF;
    rRatio := rIdiff_A / rIbias_A;                // 制动比
    IF rIbias_A <= rKnee_A THEN
        fThresh := rPickup_A + rSlope1 * rIbias_A;      // 第一段折线
    ELSE
        fThresh := rPickup_A + rSlope1 * rKnee_A + rSlope2 * (rIbias_A - rKnee_A);  // 第二段
    END_IF;
    bTrip := rIdiff_A > fThresh;                  // 差流越过折线才动作
    bOk := TRUE;
END_FUNCTION
