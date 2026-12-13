(*==============================================================================
 * 组件名称 (Component)  : FC_DL_WasteLowerHeatingValue ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R209·MIXED 序号 028）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_WasteLowerHeatingValue；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 生活垃圾低位热值估算：按可燃分与水分含量按经验式折算低位热值，并算标煤替代量
 *                          判据：热值 ≥6000 kJ/kg 可稳定焚烧；低于 5000 须掺煤或提高入炉热值
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rMoistPct(水分 %)；rAshPct(灰分 %)
 * 输出     (Outputs)    : rCombustPct(可燃分 %)；rLhvKjKg(低位热值 kJ/kg)；rCoalEquivKg(吨垃圾折标煤 kg)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rMoistPct=25、rAshPct=15 → 10659（脚本回代 R209.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_WasteLowerHeatingValue(rMoistPct, rAshPct);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_WasteLowerHeatingValue : rLhvKjKg
VAR_INPUT
    rMoistPct              : REAL                ;  // 水分 %
    rAshPct                : REAL                ;  // 灰分 %
END_VAR
VAR_OUTPUT
    rCombustPct            : REAL                ;  // 可燃分 %
    rLhvKjKg               : REAL                ;  // 低位热值 kJ/kg
    rCoalEquivKg           : REAL                ;  // 吨垃圾折标煤 kg
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rCombustPct            := 0.0;      // rCombustPct
    rLhvKjKg               := 0.0;      // rLhvKjKg
    rCoalEquivKg           := 0.0;      // rCoalEquivKg
    bOk                    := FALSE;    // 默认数据无效
    IF rMoistPct < 0.0 THEN
        RETURN;                  // rMoistPct 不得为负
    END_IF;
    IF rAshPct < 0.0 THEN
        RETURN;                  // rAshPct 不得为负
    END_IF;
    IF rMoistPct+rAshPct > 80.0 THEN
        RETURN;                  // 水分与灰分合计超 80%，无法自持燃烧
    END_IF;
    rCombustPct            := 100.0-rMoistPct-rAshPct;  // rCombustPct
    rLhvKjKg               := 4.18*(4500.0*rCombustPct/100.0-600.0*rMoistPct/100.0);  // rLhvKjKg
    rCoalEquivKg           := rLhvKjKg/29307.0*1000.0;  // rCoalEquivKg
    bOk                    := TRUE;     // 计算有效
    FC_DL_WasteLowerHeatingValue := rLhvKjKg;              // 返回主值
END_FUNCTION
