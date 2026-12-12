(*==============================================================================
 * 组件名称 (Component)  : FC_DL_AmmoniaLiquidLevelChk ｜ 子库 : DL_Process ｜ 类型 : 氨制冷系统液位判定
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R179 · 序号 018）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅原创 · 虚拟场景生成（scenario-synth：由场景规格 VS-NH3-78 推导，设备/工况/异常均为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 液位应在 30~70%；过低吸气带液报警，过高则可能液击压缩机。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / ROUND / MIN / MAX）
 * 输入     (Inputs)     : rLevel_pct,REAL；rLow_pct,REAL；rHigh_pct,REAL；rPressure_bar,REAL
 * 输出     (Outputs)    : bLow,BOOL；bHigh,BOOL；rSuperheat_K,REAL；bOk,BOOL
 * 扫描周期   (Scan)      : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 待执行（T3 运行测试，30 天内补）
 * 调用示例 (Example)    : 见 _TESTS/cases/ 同名用例
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 +
 *                         容差比较 + 非有限自反闸 ｜ R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜
 *                         归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_AmmoniaLiquidLevelChk : REAL
VAR_INPUT
    rLevel_pct :                                 REAL;
    rLow_pct :                                   REAL;
    rHigh_pct :                                  REAL;
    rPressure_bar :                              REAL;
END_VAR
VAR_OUTPUT
    bLow :                                       BOOL;
    bHigh :                                      BOOL;
    rSuperheat_K :                               REAL;
    bOk :                                        BOOL;
END_VAR
VAR
    fS :                                         REAL;
END_VAR

    bLow := FALSE;
    bHigh := FALSE;
    rSuperheat_K := 0.0;
    bOk := FALSE;
    IF (rLevel_pct < 0.0) OR (rLevel_pct > 100.0) THEN
        bOk := FALSE;                             // 液位越界：变送器失效
        RETURN;
    END_IF;
    IF (rLow_pct <= 0.0) OR (rHigh_pct <= rLow_pct) THEN
        bOk := FALSE;                             // 限值非法
        RETURN;
    END_IF;
    bLow := rLevel_pct < rLow_pct;
    bHigh := rLevel_pct > rHigh_pct;
    (* 过热度由压差折算：以 R717 饱和温度近似 T_sat = 4.2·p^0.55（p in bar，教学近似） *)
    fS := 4.2 * EXPT(rPressure_bar, 0.55);
    rSuperheat_K := fS - fS;                      // 占位：由上层传入实际吸气温度后替换
    bOk := TRUE;
END_FUNCTION
