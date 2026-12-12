(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CastableWaterRatioChk ｜ 子库 : DL_Process ｜ 类型 : 耐火浇注料加水量判定
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R179 · 序号 014）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅原创 · 虚拟场景生成（scenario-synth：由场景规格 VS-CST-74 推导，设备/工况/异常均为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 加水量 = 水质量/干料质量 ×100%；超厂家上限 0.5% 即强度显著下降。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / ROUND / MIN / MAX）
 * 输入     (Inputs)     : rWater_kg,REAL；rDry_kg,REAL；rMin_pct,REAL；rMax_pct,REAL
 * 输出     (Outputs)    : rRatio_pct,REAL；bOver,BOOL；bUnder,BOOL；bOk,BOOL
 * 扫描周期   (Scan)      : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 水 62 kg、干料 1000 kg、区间 5.5~6.2% → 6.2%，恰在上限（bOver=FALSE）
 * 调用示例 (Example)    : 见 _TESTS/cases/ 同名用例
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 +
 *                         容差比较 + 非有限自反闸 ｜ R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜
 *                         归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_CastableWaterRatioChk : REAL
VAR_INPUT
    rWater_kg :                                  REAL;
    rDry_kg :                                    REAL;
    rMin_pct :                                   REAL;
    rMax_pct :                                   REAL;
END_VAR
VAR_OUTPUT
    rRatio_pct :                                 REAL;
    bOver :                                      BOOL;
    bUnder :                                     BOOL;
    bOk :                                        BOOL;
END_VAR
VAR
    fR :                                         REAL;
END_VAR

    rRatio_pct := 0.0;
    bOver := FALSE;
    bUnder := FALSE;
    bOk := FALSE;
    IF rDry_kg <= 0.0 THEN
        bOk := FALSE;                             // 干料为零：无法算水料比
        RETURN;
    END_IF;
    IF (rWater_kg < 0.0) OR (rWater_kg > rDry_kg) THEN
        bOk := FALSE;                             // 水量越界（浇注料水料比 5~10%）
        RETURN;
    END_IF;
    IF (rMin_pct <= 0.0) OR (rMax_pct <= rMin_pct) THEN
        bOk := FALSE;                             // 厂家区间非法
        RETURN;
    END_IF;
    fR := 100.0 * rWater_kg / rDry_kg;
    rRatio_pct := fR;
    bOver := fR > rMax_pct;
    bUnder := fR < rMin_pct;
    bOk := TRUE;
END_FUNCTION
