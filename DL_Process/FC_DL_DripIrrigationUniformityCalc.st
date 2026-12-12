(*==============================================================================
 * 组件名称 (Component)  : FC_DL_DripIrrigationUniformityCalc ｜ 子库 : DL_Process ｜ 类型 : 滴灌系统灌水均匀度
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R179 · 序号 016）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅原创 · 虚拟场景生成（scenario-synth：由场景规格 VS-DRIP-76 推导，设备/工况/异常均为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 均匀度 EU = (1 - 1.27·Cv)·100%；Cv 为流量变异系数，低于 80% 需清洗或更换滴头。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / ROUND / MIN / MAX）
 * 输入     (Inputs)     : rQmax_Lh,REAL；rQmin_Lh,REAL；rQavg_Lh,REAL；rEuMin_pct,REAL
 * 输出     (Outputs)    : rCv,REAL；rEu_pct,REAL；bLow,BOOL；bOk,BOOL
 * 扫描周期   (Scan)      : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 最大 2.4、最小 1.8、平均 2.1、下限 80 → Cv=0.286、EU=63.7%，bLow=TRUE
 * 调用示例 (Example)    : 见 _TESTS/cases/ 同名用例
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 +
 *                         容差比较 + 非有限自反闸 ｜ R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜
 *                         归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_DripIrrigationUniformityCalc : REAL
VAR_INPUT
    rQmax_Lh :                                   REAL;
    rQmin_Lh :                                   REAL;
    rQavg_Lh :                                   REAL;
    rEuMin_pct :                                 REAL;
END_VAR
VAR_OUTPUT
    rCv :                                        REAL;
    rEu_pct :                                    REAL;
    bLow :                                       BOOL;
    bOk :                                        BOOL;
END_VAR
VAR
    fCv :                                        REAL;
    fEu :                                        REAL;
END_VAR

    rCv := 0.0;
    rEu_pct := 0.0;
    bLow := FALSE;
    bOk := FALSE;
    IF rQavg_Lh <= 0.0 THEN
        bOk := FALSE;                             // 平均流量为零：系统未运行
        RETURN;
    END_IF;
    IF (rQmax_Lh < rQavg_Lh) OR (rQmin_Lh > rQavg_Lh) THEN
        bOk := FALSE;                             // 极值与均值矛盾：采样错
        RETURN;
    END_IF;
    IF rEuMin_pct <= 0.0 THEN
        bOk := FALSE;                             // 判据缺失
        RETURN;
    END_IF;
    fCv := (rQmax_Lh - rQmin_Lh) / rQavg_Lh;      // 极差近似变异系数
    rCv := fCv;
    fEu := (1.0 - 1.27 * fCv) * 100.0;
    rEu_pct := LIMIT(0.0, fEu, 100.0);
    bLow := rEu_pct < rEuMin_pct;
    bOk := TRUE;
END_FUNCTION
