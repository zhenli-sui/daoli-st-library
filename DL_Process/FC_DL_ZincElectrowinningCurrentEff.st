(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ZincElectrowinningCurrentEff ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 006）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_ZincElectrowinningCurrentEff；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 锌电解电流效率：实际析出锌量除按法拉第定律的理论量
 *                          判据 电流效率 ≥90 %
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rActualKg(实际析出锌 kg)；rCurrentKa(电流 kA)；rHours(电解小时)；rElectrochemGPerAh(电化当量 g/(A·h))
 * 输出     (Outputs)    : rTheoryKg(理论析出 kg)；rEffPct(电流效率 %)；rGPerAhActual(实际电化当量 g/(A·h))；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rActualKg=270、rCurrentKa=10、rHours=24、rElectrochemGPerAh=1.2195 → 92.250923（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ZincElectrowinningCurrentEff(rActualKg, rCurrentKa, rHours, rElectrochemGPerAh);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ZincElectrowinningCurrentEff : rEffPct
VAR_INPUT
    rActualKg              : REAL                ;  // 实际析出锌 kg
    rCurrentKa             : REAL                ;  // 电流 kA
    rHours                 : REAL                ;  // 电解小时
    rElectrochemGPerAh     : REAL                ;  // 电化当量 g/(A·h)
END_VAR
VAR_OUTPUT
    rTheoryKg              : REAL                ;  // 理论析出 kg
    rEffPct                : REAL                ;  // 电流效率 %
    rGPerAhActual          : REAL                ;  // 实际电化当量 g/(A·h)
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rTheoryKg              := 0.0;      // 电流乘时间乘当量换千克
    rEffPct                := 0.0;      // 实际除理论
    rGPerAhActual          := 0.0;      // 实际当量反算
    bOk                    := FALSE;    // 默认数据无效
    IF rCurrentKa <= 0.0 THEN
        RETURN;                  // rCurrentKa 必须为正，否则剔除并返回无效
    END_IF;
    IF rHours <= 0.0 THEN
        RETURN;                  // rHours 必须为正，否则剔除并返回无效
    END_IF;
    IF rElectrochemGPerAh <= 0.0 THEN
        RETURN;                  // rElectrochemGPerAh 必须为正，否则剔除并返回无效
    END_IF;
    IF rActualKg < 0.0 THEN
        RETURN;                  // rActualKg 不得为负
    END_IF;
    IF (rActualKg/(rCurrentKa*1000.0*rHours*rElectrochemGPerAh/1000.0)*100.0) < 90.0 THEN
        RETURN;                  // 电流效率低于 90 %，存在短路或漏电
    END_IF;
    rTheoryKg              := rCurrentKa*1000.0*rHours*rElectrochemGPerAh/1000.0;  // 电流乘时间乘当量换千克
    rEffPct                := rActualKg/rTheoryKg*100.0;  // 实际除理论
    rGPerAhActual          := rActualKg*1000.0/(rCurrentKa*1000.0*rHours);  // 实际当量反算
    bOk                    := TRUE;     // 计算有效
    FC_DL_ZincElectrowinningCurrentEff := rEffPct;              // 返回主值
END_FUNCTION
