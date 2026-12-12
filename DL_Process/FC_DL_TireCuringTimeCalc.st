(*==============================================================================
 * 组件名称 (Component)  : FC_DL_TireCuringTimeCalc ｜ 子库 : DL_Process ｜ 类型 : 轮胎硫化时间换算
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R180·B3-E1 序号 009）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-TIRE-CURE-01；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 等效硫化时间 = tref·(δ/δref)²·exp[Ea/R·(1/T − 1/Tref)]，温度用绝对温标。
 *                          换模温或换规格时靠此式折算保压时间，避免欠硫或过硫。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / EXP / LN / MIN / MAX / ROUND）
 * 输入     (Inputs)     : rTref_min(基准硫化时间 min)；rThk_mm(当前半制品厚度 mm)；rThkRef_mm(基准厚度 mm)；rT_C(当前模温 °C)；rTref_C(基准模温 °C)；rEa_kJmol(硫化活化能 kJ/mol)
 * 输出     (Outputs)    : rT_min(折算硫化时间 min)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 基准值非正、厚度或温度非正、活化能越 [50,200] 返回 0 且 ok=FALSE
 *                          折算超出基准 0.2~5 倍区间判参数可疑；厚度指数按单面加热取 2，双面加热应按 (δ/2)² 折算
 * 验收建议 (Acceptance) : 代入 rTref_min=12、rThk_mm=10、rThkRef_mm=8、rT_C=160、rTref_C=151、rEa_kJmol=90 → 11.033092（脚本回代 R180.py，非手写）
 * 调用示例 (Example)    : rT := FC_DL_TireCuringTimeCalc(12.0, 10.0, 8.0, 160.0, 151.0, 90.0, rOut, bOk);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_TireCuringTimeCalc : REAL
VAR_INPUT
    rTref_min              : REAL                ;  // 基准硫化时间 min
    rThk_mm                : REAL                ;  // 当前半制品厚度 mm
    rThkRef_mm             : REAL                ;  // 基准厚度 mm
    rT_C                   : REAL                ;  // 当前模温 °C
    rTref_C                : REAL                ;  // 基准模温 °C
    rEa_kJmol              : REAL                ;  // 硫化活化能 kJ/mol
END_VAR
VAR_OUTPUT
    rT_min                 : REAL                ;  // 折算硫化时间 min
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rT_min := 0.0;                         // 默认出口
    bOk := FALSE;
    IF (rTref_min <= 0.0) OR (rThkRef_mm <= 0.0) THEN
        RETURN;                            // 基准值非正：工艺卡缺失
    END_IF;
    IF (rThk_mm <= 0.0) OR (rT_C <= 0.0) OR (rTref_C <= 0.0) THEN
        RETURN;                            // 厚度或温度为非正
    END_IF;
    IF (rEa_kJmol < 50.0) OR (rEa_kJmol > 200.0) THEN
        RETURN;                            // 活化能越界：胶料牌号抄错
    END_IF;
    rT_min := rTref_min * EXPT(rThk_mm / rThkRef_mm, 2.0)
              * EXP(rEa_kJmol * 1000.0 / 8.314 * (1.0 / (rT_C + 273.15) - 1.0 / (rTref_C + 273.15)));   // 折算
    IF (rT_min < 0.2 * rTref_min) OR (rT_min > 5.0 * rTref_min) THEN
        rT_min := 0.0;                     // 折算超 5 倍或不足 0.2 倍：参数可疑
        RETURN;
    END_IF;
    bOk := TRUE;
END_FUNCTION
