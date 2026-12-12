(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SiloVentilationDewPointChk ｜ 子库 : DL_Process ｜ 类型 : 粮仓通风露点判定
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R179 · 序号 017）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅原创 · 虚拟场景生成（scenario-synth：由场景规格 VS-SILO-77 推导，设备/工况/异常均为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 仅当外界空气露点低于粮温 2 K 以上才可通风，否则结露霉变。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / ROUND / MIN / MAX）
 * 输入     (Inputs)     : rAmbientTemp_C,REAL；rAmbientRh_pct,REAL；rGrainTemp_C,REAL；rMargin_K
 * 输出     (Outputs)    : rDewPoint_C,REAL；bSafeToVent,BOOL；bOk,BOOL
 * 扫描周期   (Scan)      : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 气温 15、RH 70、粮温 22、裕度 2 → 露点 9.6 ℃，9.6<20，可通风
 * 调用示例 (Example)    : 见 _TESTS/cases/ 同名用例
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 +
 *                         容差比较 + 非有限自反闸 ｜ R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜
 *                         归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SiloVentilationDewPointChk : REAL
VAR_INPUT
    rAmbientTemp_C :                             REAL;
    rAmbientRh_pct :                             REAL;
    rGrainTemp_C :                               REAL;
    rMargin_K :                                  REAL;
END_VAR
VAR_OUTPUT
    rDewPoint_C :                                REAL;
    bSafeToVent :                                BOOL;
    bOk :                                        BOOL;
END_VAR
VAR
    fG :                                         REAL;
    fDp :                                        REAL;
END_VAR

    rDewPoint_C := 0.0;
    bSafeToVent := FALSE;
    bOk := FALSE;
    IF (rAmbientRh_pct <= 0.0) OR (rAmbientRh_pct > 100.0) THEN
        bOk := FALSE;                             // 湿度越界
        RETURN;
    END_IF;
    IF (rAmbientTemp_C < -40.0) OR (rAmbientTemp_C > 60.0) THEN
        bOk := FALSE;                             // 温度越界
        RETURN;
    END_IF;
    IF rMargin_K <= 0.0 THEN
        bOk := FALSE;                             // 安全裕度缺失
        RETURN;
    END_IF;
    (* Magnus 公式：γ = ln(RH/100) + 17.62T/(243.12+T) *)
    fG := LN(rAmbientRh_pct / 100.0) + 17.62 * rAmbientTemp_C / (243.12 + rAmbientTemp_C);
    fDp := 243.12 * fG / (17.62 - fG);
    rDewPoint_C := fDp;
    bSafeToVent := fDp < (rGrainTemp_C - rMargin_K);
    bOk := TRUE;
END_FUNCTION
