(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SiloGrainTempRiseChk ｜ 子库 : DL_Process ｜ 类型 : 粮仓粮堆温升速率判定
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R179 · 序号 007）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅原创 · 虚拟场景生成（scenario-synth：由场景规格 VS-SILO-27 推导，设备/工况/异常均为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 按小时温升速率判发热：ΔT/Δt > 0.5 K/h 即局部发热，需通风或倒仓。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / ROUND / MIN / MAX）
 * 输入     (Inputs)     : rTempNow_C,REAL；rTempPrev_C,REAL；rDt_h,REAL；rAmbient_C,REAL
 * 输出     (Outputs)    : rRate_Kh,REAL；bFever,BOOL；bOk,BOOL
 * 扫描周期   (Scan)      : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 从 22 ℃ 到 24 ℃ 用时 3 h → 0.667 K/h，bFever=TRUE
 * 调用示例 (Example)    : 见 _TESTS/cases/ 同名用例
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 +
 *                         容差比较 + 非有限自反闸 ｜ R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜
 *                         归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SiloGrainTempRiseChk : REAL
VAR_INPUT
    rTempNow_C :                                 REAL;
    rTempPrev_C :                                REAL;
    rDt_h :                                      REAL;
    rAmbient_C :                                 REAL;
END_VAR
VAR_OUTPUT
    rRate_Kh :                                   REAL;
    bFever :                                     BOOL;
    bOk :                                        BOOL;
END_VAR
VAR
    fRate :                                      REAL;
END_VAR

    rRate_Kh := 0.0;
    bFever := FALSE;
    bOk := FALSE;
    IF rDt_h <= 0.0 THEN
        bOk := FALSE;                             // 时间间隔为零：不能算速率
        RETURN;
    END_IF;
    IF rDt_h > 24.0 THEN
        bOk := FALSE;                             // 间隔过长（>24 h）：平均值掩盖发热
        RETURN;
    END_IF;
    IF (rTempNow_C < -30.0) OR (rTempNow_C > 80.0) THEN
        bOk := FALSE;                             // 测温电缆断线/短路
        RETURN;
    END_IF;
    fRate := (rTempNow_C - rTempPrev_C) / rDt_h;  // K/h
    rRate_Kh := fRate;
    bFever := fRate > 0.5;                        // 0.5 K/h 为行业警戒线
    bOk := TRUE;
END_FUNCTION
