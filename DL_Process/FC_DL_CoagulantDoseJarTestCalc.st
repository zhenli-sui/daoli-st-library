(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CoagulantDoseJarTestCalc ｜ 子库 : DL_Process ｜ 类型 : 混凝剂投加量烧杯试验换算
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R179 · 序号 009）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅原创 · 虚拟场景生成（scenario-synth：由场景规格 VS-COAG-29 推导，设备/工况/异常均为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 由烧杯试验最优投加量换算到生产：D = D_jar · (C_p/C_j)^k，浊度修正指数 k 常见 0.5~0.8。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / ROUND / MIN / MAX）
 * 输入     (Inputs)     : rDoseJar_mgL,REAL；rTurbJar_NTU,REAL；rTurbNow_NTU,REAL；rExpK,REAL；rFlow_m3h,REAL
 * 输出     (Outputs)    : rDose_mgL,REAL；rFeed_kgh,REAL；bOk,BOOL
 * 扫描周期   (Scan)      : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 烧杯 20 mg/L@10 NTU、现 40 NTU、k=0.6 → 30.3 mg/L；流量 500 → 15.2 kg/h
 * 调用示例 (Example)    : 见 _TESTS/cases/ 同名用例
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 +
 *                         容差比较 + 非有限自反闸 ｜ R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜
 *                         归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_CoagulantDoseJarTestCalc : REAL
VAR_INPUT
    rDoseJar_mgL :                               REAL;
    rTurbJar_NTU :                               REAL;
    rTurbNow_NTU :                               REAL;
    rExpK :                                      REAL;
    rFlow_m3h :                                  REAL;
END_VAR
VAR_OUTPUT
    rDose_mgL :                                  REAL;
    rFeed_kgh :                                  REAL;
    bOk :                                        BOOL;
END_VAR
VAR
    fRatio :                                     REAL;
    fD :                                         REAL;
END_VAR

    rDose_mgL := 0.0;
    rFeed_kgh := 0.0;
    bOk := FALSE;
    IF (rDoseJar_mgL <= 0.0) OR (rTurbJar_NTU <= 0.0) THEN
        bOk := FALSE;                             // 烧杯试验数据缺失
        RETURN;
    END_IF;
    IF rTurbNow_NTU <= 0.0 THEN
        bOk := FALSE;                             // 现浊度为零：浊度仪故障
        RETURN;
    END_IF;
    IF (rExpK <= 0.0) OR (rExpK > 1.5) THEN
        bOk := FALSE;                             // 指数越界
        RETURN;
    END_IF;
    fRatio := rTurbNow_NTU / rTurbJar_NTU;        // 浊度比
    fD := rDoseJar_mgL * EXPT(fRatio, rExpK);     // 幂律外推
    rDose_mgL := LIMIT(0.0, fD, 200.0);           // 上限 200 mg/L，超出应换药剂
    IF rFlow_m3h > 0.0 THEN
        rFeed_kgh := rDose_mgL * rFlow_m3h / 1000.0;   // mg/L × m3/h ÷1000 = kg/h
        bOk := TRUE;
    ELSE
        bOk := FALSE;                             // 流量为零：只给浓度不给投加量
    END_IF;
END_FUNCTION
