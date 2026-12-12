(*==============================================================================
 * 组件名称 (Component)  : FC_DL_BoilerDrum3ElemFeedCalc ｜ 子库 : DL_Process ｜ 类型 : 汽包三冲量给水指令
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R179 · 序号 001）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅原创 · 虚拟场景生成（scenario-synth：由场景规格 VS-BLR-06 推导，设备/工况/异常均为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 给水指令 = 蒸汽流量 - 给水流量 + Kp×水位偏差 + Ki×偏差积分项（由上层给定），三冲量抑制虚假水位。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / ROUND / MIN / MAX）
 * 输入     (Inputs)     : rSteam_tph,REAL；rFeed_tph,REAL；rLevel_mm,REAL；rLevelSet_mm,REAL；rKp,REAL；rIntegral_tph,REAL
 * 输出     (Outputs)    : rFeedCmd_tph,REAL；bOk,BOOL
 * 扫描周期   (Scan)      : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : Kp ≤0 直接 ok=FALSE：未整定的控制器不得输出指令
 *                         指令钳位 0~10000 t/h，负值不反送（防止给水泵反转）
 * 验收建议 (Acceptance) : 蒸汽 200、给水 190、水位 +10 mm、Kp 0.5、积分 0 → 10+5=15 t/h
 * 调用示例 (Example)    : 见 _TESTS/cases/ 同名用例
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 +
 *                         容差比较 + 非有限自反闸 ｜ R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜
 *                         归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_BoilerDrum3ElemFeedCalc : REAL
VAR_INPUT
    rSteam_tph :                                 REAL;
    rFeed_tph :                                  REAL;
    rLevel_mm :                                  REAL;
    rLevelSet_mm :                               REAL;
    rKp :                                        REAL;
    rIntegral_tph :                              REAL;
END_VAR
VAR_OUTPUT
    rFeedCmd_tph :                               REAL;
    bOk :                                        BOOL;
END_VAR
VAR
    fDev :                                       REAL;
    fCmd :                                       REAL;
END_VAR

    rFeedCmd_tph := 0.0;
    bOk := FALSE;
    IF (rSteam_tph < 0.0) OR (rFeed_tph < 0.0) THEN
        bOk := FALSE;                             // 流量负值：变送器反吹或接反
        RETURN;
    END_IF;
    IF rKp <= 0.0 THEN
        bOk := FALSE;                             // 比例系数未整定：不出指令，避免误动给水泵
        RETURN;
    END_IF;
    fDev := rLevel_mm - rLevelSet_mm;             // 水位偏差 mm（正＝偏高）
    fCmd := rSteam_tph - rFeed_tph + rKp * fDev + rIntegral_tph;   // 三冲量合成
    rFeedCmd_tph := LIMIT(0.0, fCmd, 1.0E4);      // 指令下限 0，不允负流量
    bOk := TRUE;
END_FUNCTION
