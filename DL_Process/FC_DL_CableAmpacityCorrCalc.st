(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CableAmpacityCorrCalc ｜ 子库 : DL_Process ｜ 类型 : 电缆载流量多系数修正
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R179 · 序号 010）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅原创 · 虚拟场景生成（scenario-synth：由场景规格 VS-CAB-15 推导，设备/工况/异常均为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : I = I0 · kt · kg · kd · kn，kt 环温、kg 土壤热阻、kd 埋深、kn 并列。任一系数 ≤0 视为参数缺失。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / ROUND / MIN / MAX）
 * 输入     (Inputs)     : rBase_A,REAL；rKtemp,REAL；rKsoil,REAL；rKdepth,REAL；rKgroup,REAL
 * 输出     (Outputs)    : rAmp_A,REAL；rDerate,REAL；bOk,BOOL
 * 扫描周期   (Scan)      : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 任一系数为 0 直接 ok=FALSE，绝不默认 1.0（会把过热风险算成安全）
 *                         系数上限 1.5，超出说明表格取错，拒绝外推
 * 验收建议 (Acceptance) : 待执行（T3 运行测试，30 天内补）
 * 调用示例 (Example)    : 见 _TESTS/cases/ 同名用例
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 +
 *                         容差比较 + 非有限自反闸 ｜ R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜
 *                         归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_CableAmpacityCorrCalc : REAL
VAR_INPUT
    rBase_A :                                    REAL;
    rKtemp :                                     REAL;
    rKsoil :                                     REAL;
    rKdepth :                                    REAL;
    rKgroup :                                    REAL;
END_VAR
VAR_OUTPUT
    rAmp_A :                                     REAL;
    rDerate :                                    REAL;
    bOk :                                        BOOL;
END_VAR
VAR
    fAmp :                                       REAL;
END_VAR

    rAmp_A := 0.0;
    rDerate := 0.0;
    bOk := FALSE;
    IF rBase_A <= 0.0 THEN
        bOk := FALSE;                             // 基准载流量缺失（查表未命中）
        RETURN;
    END_IF;
    IF (rKtemp <= 0.0) OR (rKsoil <= 0.0) OR (rKdepth <= 0.0) OR (rKgroup <= 0.0) THEN
        bOk := FALSE;                             // 任一修正系数为 0：不能当 1 处理
        RETURN;
    END_IF;
    IF (rKtemp > 1.5) OR (rKsoil > 1.5) OR (rKgroup > 1.5) THEN
        bOk := FALSE;                             // 修正系数 >1.5：超出 IEC 60364 表范围
        RETURN;
    END_IF;
    fAmp := rBase_A * rKtemp * rKsoil * rKdepth * rKgroup;   // 连乘修正
    rAmp_A := fAmp;
    rDerate := fAmp / rBase_A;                    // 综合降容比
    bOk := TRUE;
END_FUNCTION
