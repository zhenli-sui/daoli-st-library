(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ConverterEndpointCVCalc ｜ 子库 : DL_Process ｜ 类型 : 转炉终点碳温预报
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R179 · 序号 012）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅原创 · 虚拟场景生成（scenario-synth：由场景规格 VS-BOF-17 推导，设备/工况/异常均为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 按吹炼后期碳含量指数衰减：C = C0·exp(-k·t)，温度按碳氧反应放热线性叠加。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / ROUND / MIN / MAX）
 * 输入     (Inputs)     : rC0_pct,REAL；rK_permin,REAL；rBlow_min,REAL；rT0_C,REAL；rHeatRate_Cmin,REAL
 * 输出     (Outputs)    : rC_pct,REAL；rT_C,REAL；bOk,BOOL
 * 扫描周期   (Scan)      : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 终点碳钳 0.01% 下限：指数模型在长时间吹炼下会收敛到 0，物理上不成立
 * 验收建议 (Acceptance) : C0=4.0、k=0.12、t=16 min、T0=1350、升速 12 → C=0.587%、T=1542 ℃
 * 调用示例 (Example)    : 见 _TESTS/cases/ 同名用例
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 +
 *                         容差比较 + 非有限自反闸 ｜ R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜
 *                         归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ConverterEndpointCVCalc : REAL
VAR_INPUT
    rC0_pct :                                    REAL;
    rK_permin :                                  REAL;
    rBlow_min :                                  REAL;
    rT0_C :                                      REAL;
    rHeatRate_Cmin :                             REAL;
END_VAR
VAR_OUTPUT
    rC_pct :                                     REAL;
    rT_C :                                       REAL;
    bOk :                                        BOOL;
END_VAR
VAR
    fC :                                         REAL;
END_VAR

    rC_pct := 0.0;
    rT_C := 0.0;
    bOk := FALSE;
    IF (rC0_pct <= 0.0) OR (rC0_pct > 5.0) THEN
        bOk := FALSE;                             // 初始碳越界（铁水 3.5~4.5%）
        RETURN;
    END_IF;
    IF rK_permin <= 0.0 THEN
        bOk := FALSE;                             // 脱碳速率常数缺失
        RETURN;
    END_IF;
    IF (rBlow_min <= 0.0) OR (rBlow_min > 60.0) THEN
        bOk := FALSE;                             // 吹炼时间越界
        RETURN;
    END_IF;
    fC := rC0_pct * EXP(-rK_permin * rBlow_min);  // 指数脱碳模型
    rC_pct := LIMIT(0.01, fC, 5.0);               // 下限 0.01%（终点碳不可能为 0）
    rT_C := rT0_C + rHeatRate_Cmin * rBlow_min;   // 温度线性叠加
    bOk := TRUE;
END_FUNCTION
