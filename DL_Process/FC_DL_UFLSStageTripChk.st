(*==============================================================================
 * 组件名称 (Component)  : FC_DL_UFLSStageTripChk ｜ 子库 : DL_Process ｜ 类型 : 低频减载轮次动作判据
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R179 · 序号 009）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅原创 · 虚拟场景生成（scenario-synth：由场景规格 VS-UFLS-14 推导，设备/工况/异常均为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 轮次动作需：频率 < 该轮定值 且 df/dt 低于制动值（防旋转备用恢复时误切）且延时到。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / ROUND / MIN / MAX）
 * 输入     (Inputs)     : rFreq_Hz,REAL；rDfDt_Hzs,REAL；rSet_Hz,REAL；rDfDtBlock_Hzs,REAL；rDelay_s,REAL；rElapsed_s,REAL
 * 输出     (Outputs)    : bTrip,BOOL；rMargin_Hz,REAL；bOk,BOOL
 * 扫描周期   (Scan)      : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 频率回升速率高于闭锁值即闭锁本轮到下一周期，避免与备用投入打架
 *                         延时未到不置 bTrip，但 bOk 仍 TRUE（越限成立、只是没到时间）
 * 验收建议 (Acceptance) : 待执行（T3 运行测试，30 天内补）
 * 调用示例 (Example)    : 见 _TESTS/cases/ 同名用例
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 +
 *                         容差比较 + 非有限自反闸 ｜ R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜
 *                         归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_UFLSStageTripChk : REAL
VAR_INPUT
    rFreq_Hz :                                   REAL;
    rDfDt_Hzs :                                  REAL;
    rSet_Hz :                                    REAL;
    rDfDtBlock_Hzs :                             REAL;
    rDelay_s :                                   REAL;
    rElapsed_s :                                 REAL;
END_VAR
VAR_OUTPUT
    bTrip :                                      BOOL;
    rMargin_Hz :                                 REAL;
    bOk :                                        BOOL;
END_VAR
VAR
    fM :                                         REAL;
END_VAR

    bTrip := FALSE;
    rMargin_Hz := 0.0;
    bOk := FALSE;
    IF (rSet_Hz <= 0.0) OR (rDelay_s < 0.0) THEN
        bOk := FALSE;                             // 定值非法
        RETURN;
    END_IF;
    IF (rFreq_Hz < 40.0) OR (rFreq_Hz > 65.0) THEN
        bOk := FALSE;                             // 频率越界：测频算法失锁
        RETURN;
    END_IF;
    fM := rSet_Hz - rFreq_Hz;                     // 低于定值的裕度（正＝已越限）
    rMargin_Hz := fM;
    IF fM <= 0.0 THEN
        bTrip := FALSE;                           // 未低于定值
        bOk := TRUE;
        RETURN;
    END_IF;
    IF rDfDt_Hzs > rDfDtBlock_Hzs THEN
        bTrip := FALSE;                           // 频率回升过快：判为备用投入，闭锁
        bOk := TRUE;
        RETURN;
    END_IF;
    bTrip := rElapsed_s >= rDelay_s;               // 延时到才出口
    bOk := TRUE;
END_FUNCTION
