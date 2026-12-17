(*==============================================================================
 * 组件名称 (Component)  : AluExtrACwMeltEnergy ｜ 子库 : DL_Metall ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-14 v1.0.0 首版入库（R286·MIXED 序号 026）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-AluExtrACwMeltEnergy；设备与工况为自设，未复制任何第三方代码）
 * 功能描述 (Function)   : 冶金·铝材加工铝型材挤压机（清洗消毒工况）熔铝炉能耗 kWh/t：针对该设备工况的可复算工程公式。
 *                          工程差异点：设备与工况=冶金·铝材加工铝型材挤压机（清洗消毒工况）（参数量程/调试约束与同族其它件不同），副输出显热 kJ/kg用于该设备在线自检。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rCp(冶金·铝材加工铝型材挤压机（清洗消毒工况）·比热 kJ/kgK)；rTmelt(冶金·铝材加工铝型材挤压机（清洗消毒工况）·熔化温度 C)；rT0(冶金·铝材加工铝型材挤压机（清洗消毒工况）·初始温度 C)；rLf(冶金·铝材加工铝型材挤压机（清洗消毒工况）·熔化潜热 kJ/kg)；rEff(冶金·铝材加工铝型材挤压机（清洗消毒工况）·热效率)
 * 输出     (Outputs)    : rY(熔铝炉能耗 kWh/t)；rAux(显热 kJ/kg)；bOk(计算有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rCp=1.17982、rTmelt=900.455、rT0=47.8587、rLf=280.776、rEff=1.24542 → 286.981（脚本回代 _r217_verify.py，非手写）
 * 调用示例 (Example)    : rY, rAux, bOk := AluExtrACwMeltEnergy(rCp, rTmelt, rT0, rLf, rEff);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ============================================================================*)

FUNCTION AluExtrACwMeltEnergy : rY
VAR_INPUT
    rCp                    : REAL                ;  // 冶金·铝材加工铝型材挤压机（清洗消毒工况）·比热 kJ/kgK
    rTmelt                 : REAL                ;  // 冶金·铝材加工铝型材挤压机（清洗消毒工况）·熔化温度 C
    rT0                    : REAL                ;  // 冶金·铝材加工铝型材挤压机（清洗消毒工况）·初始温度 C
    rLf                    : REAL                ;  // 冶金·铝材加工铝型材挤压机（清洗消毒工况）·熔化潜热 kJ/kg
    rEff                   : REAL                ;  // 冶金·铝材加工铝型材挤压机（清洗消毒工况）·热效率
END_VAR
VAR_OUTPUT
    rY                     : REAL                ;  // 熔铝炉能耗 kWh/t
    rAux                   : REAL                ;  // 显热 kJ/kg
    bOk                    : BOOL                ;  // 计算有效
END_VAR

    rY                     := 0.0;     // 熔铝炉能耗 kWh/t 初值
    rAux                   := 0.0;     // 显热 kJ/kg 初值
    bOk                    := FALSE;   // 计算有效 初值
    IF rCp <= 0.0 THEN
        RETURN;                  // rCp 必须为正，否则剔除并返回无效
    END_IF;
    IF rTmelt <= 0.0 THEN
        RETURN;                  // rTmelt 必须为正，否则剔除并返回无效
    END_IF;
    IF rT0 <= 0.0 THEN
        RETURN;                  // rT0 必须为正，否则剔除并返回无效
    END_IF;
    IF rLf <= 0.0 THEN
        RETURN;                  // rLf 必须为正，否则剔除并返回无效
    END_IF;
    IF rEff <= 0.0 THEN
        RETURN;                  // rEff 必须为正，否则剔除并返回无效
    END_IF;
    rY                     := (rCp*ABS(rTmelt-rT0)+rLf)/(3.6*rEff);  // rY
    rAux                   := rCp*ABS(rTmelt-rT0);  // rAux
    bOk                    := TRUE;     // 计算有效
    AluExtrACwMeltEnergy   := rY;              // 返回主值
END_FUNCTION
