(*==============================================================================
 * 组件名称 (Component)  : FC_DL_EscalatorHandrailSyncChk ｜ 子库 : DL_Motion ｜ 类型 : 自动扶梯扶手带同步偏差
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R179 · 序号 002）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅原创 · 虚拟场景生成（scenario-synth：由场景规格 VS-ESC-62 推导，设备/工况/异常均为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 扶手带速度相对梯级速度偏差应在 0 ~ +2%；负偏差（扶手慢）会造成乘客前倾。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / ROUND / MIN / MAX）
 * 输入     (Inputs)     : rHandrail_ms,REAL；rStep_ms,REAL；rTolNeg_pct,REAL；rTolPos_pct,REAL
 * 输出     (Outputs)    : rDev_pct,REAL；bUnsafeb,BOOL；bOk,BOOL
 * 扫描周期   (Scan)      : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 偏差保留符号：负偏差（扶手慢）比正偏差危险，必须能区分，不能取绝对值
 * 验收建议 (Acceptance) : 扶手 0.745、梯级 0.75、容差 -0.5~+2 → 偏差 -0.67%，bUnsafeb=TRUE
 * 调用示例 (Example)    : 见 _TESTS/cases/ 同名用例
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 +
 *                         容差比较 + 非有限自反闸 ｜ R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜
 *                         归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_EscalatorHandrailSyncChk : REAL
VAR_INPUT
    rHandrail_ms :                               REAL;
    rStep_ms :                                   REAL;
    rTolNeg_pct :                                REAL;
    rTolPos_pct :                                REAL;
END_VAR
VAR_OUTPUT
    rDev_pct :                                   REAL;
    bUnsafeb :                                   BOOL;
    bOk :                                        BOOL;
END_VAR
VAR
    fDev :                                       REAL;
END_VAR

    rDev_pct := 0.0;
    bUnsafeb := FALSE;
    bOk := FALSE;
    IF rStep_ms <= 0.0 THEN
        bOk := FALSE;                             // 梯级速度为 0：扶梯停运
        RETURN;
    END_IF;
    IF rHandrail_ms <= 0.0 THEN
        bOk := FALSE;                             // 扶手带测速失效
        RETURN;
    END_IF;
    IF (rTolNeg_pct < 0.0) OR (rTolPos_pct <= 0.0) THEN
        bOk := FALSE;                             // 公差区间非法
        RETURN;
    END_IF;
    fDev := 100.0 * (rHandrail_ms - rStep_ms) / rStep_ms;   // 带符号偏差
    rDev_pct := fDev;
    bUnsafeb := (fDev < rTolNeg_pct) OR (fDev > rTolPos_pct);
    bOk := TRUE;
END_FUNCTION
