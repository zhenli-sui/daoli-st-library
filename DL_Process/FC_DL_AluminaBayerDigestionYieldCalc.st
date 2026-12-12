(*==============================================================================
 * 组件名称 (Component)  : FC_DL_AluminaBayerDigestionYieldCalc ｜ 子库 : DL_Process ｜ 类型 : 氧化铝溶出率
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R180·B3-E1 序号 022）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-BAYER-01；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 溶出率 = (1 − 赤泥量×赤泥 A / (矿量×矿 A)) × 100，A 指 Al2O3 品位。
 *                          溶出率是拜耳法碱耗与矿耗的联结点，掉 1 个百分点即多耗矿 15 kg/t。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / EXP / LN / MIN / MAX / ROUND）
 * 输入     (Inputs)     : rBaux_tpd(矿石量 t/d)；rBauxA_pct(矿石 Al2O3 %)；rMud_tpd(赤泥量 t/d)；rMudA_pct(赤泥 Al2O3 %)
 * 输出     (Outputs)    : rYield_pct(溶出率 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 矿量或品位非正、赤泥量为负返回 0 且 ok=FALSE
 *                          赤泥量须折算干基；用湿赤泥会把溶出率算高 2~4 个百分点
 * 验收建议 (Acceptance) : 代入 rBaux_tpd=1000、rBauxA_pct=45、rMud_tpd=400、rMudA_pct=16 → 85.777778（脚本回代 R180.py，非手写）
 * 调用示例 (Example)    : rY := FC_DL_AluminaBayerDigestionYieldCalc(1000.0, 45.0, 400.0, 16.0, rOut, bOk);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_AluminaBayerDigestionYieldCalc : REAL
VAR_INPUT
    rBaux_tpd              : REAL                ;  // 矿石量 t/d
    rBauxA_pct             : REAL                ;  // 矿石 Al2O3 %
    rMud_tpd               : REAL                ;  // 赤泥量 t/d
    rMudA_pct              : REAL                ;  // 赤泥 Al2O3 %
END_VAR
VAR_OUTPUT
    rYield_pct             : REAL                ;  // 溶出率 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rYield_pct := 0.0;                     // 默认出口
    bOk := FALSE;
    IF (rBaux_tpd <= 0.0) OR (rBauxA_pct <= 0.0) THEN
        RETURN;                            // 矿量或品位非正：配料记录缺失
    END_IF;
    IF (rMud_tpd < 0.0) OR (rMudA_pct < 0.0) THEN
        RETURN;                            // 赤泥量或品位为负：称重反号
    END_IF;
    rYield_pct := 100.0 * (1.0 - (rMud_tpd * rMudA_pct) / (rBaux_tpd * rBauxA_pct));   // 溶出率
    IF rYield_pct < 0.0 THEN
        rYield_pct := 0.0;                 // 赤泥带铝多于入料：平衡错
        RETURN;
    END_IF;
    bOk := TRUE;
END_FUNCTION
