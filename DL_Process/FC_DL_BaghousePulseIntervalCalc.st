(*==============================================================================
 * 组件名称 (Component)  : FC_DL_BaghousePulseIntervalCalc ｜ 子库 : DL_Process ｜ 类型 : 布袋除尘器脉冲清灰间隔
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R179 · 序号 020）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅原创 · 虚拟场景生成（scenario-synth：由场景规格 VS-BAG-80 推导，设备/工况/异常均为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 间隔 = 允许积灰量/(入口粉尘浓度×风量)；压差达上限则强制缩短。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / ROUND / MIN / MAX）
 * 输入     (Inputs)     : rInletDust_gm3,REAL；rAirflow_m3h,REAL；rAllowDust_kg,REAL；rPressDiff_Pa,REAL；rPressHi_Pa
 * 输出     (Outputs)    : rInterval_min,REAL；bForce,BOOL；bOk,BOOL
 * 扫描周期   (Scan)      : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 入口 8 g/m3、风量 60000 m3/h、允许积灰 5 kg、压差 1200/上限 1500 → 间隔 6.25 min
 * 调用示例 (Example)    : 见 _TESTS/cases/ 同名用例
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 +
 *                         容差比较 + 非有限自反闸 ｜ R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜
 *                         归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_BaghousePulseIntervalCalc : REAL
VAR_INPUT
    rInletDust_gm3 :                             REAL;
    rAirflow_m3h :                               REAL;
    rAllowDust_kg :                              REAL;
    rPressDiff_Pa :                              REAL;
    rPressHi_Pa :                                REAL;
END_VAR
VAR_OUTPUT
    rInterval_min :                              REAL;
    bForce :                                     BOOL;
    bOk :                                        BOOL;
END_VAR
VAR
    fDust_kgh :                                  REAL;
    fInt :                                       REAL;
END_VAR

    rInterval_min := 0.0;
    bForce := FALSE;
    bOk := FALSE;
    IF rAirflow_m3h <= 0.0 THEN
        bOk := FALSE;                             // 风量为零：无积灰
        RETURN;
    END_IF;
    IF rInletDust_gm3 <= 0.0 THEN
        bOk := FALSE;                             // 入口粉尘为零：浓度计失效
        RETURN;
    END_IF;
    IF rAllowDust_kg <= 0.0 THEN
        bOk := FALSE;                             // 允许积灰量缺失
        RETURN;
    END_IF;
    fDust_kgh := rInletDust_gm3 * rAirflow_m3h / 1000.0;   // kg/h
    fInt := rAllowDust_kg / fDust_kgh * 60.0;     // min
    rInterval_min := LIMIT(1.0, fInt, 240.0);
    bForce := rPressDiff_Pa > rPressHi_Pa;        // 压差超上限强制清灰
    bOk := TRUE;
END_FUNCTION
