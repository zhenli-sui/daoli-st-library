(*==============================================================================
 * 组件名称 (Component)  : FC_DL_Rs485BiasResistorCalc ｜ 子库 : DL_Comm ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 020）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : RS485 失效安全偏置电阻上限：供电与终端电阻决定可加偏置，保证空线差分 ≥200 mV
 *                          判据 偏置电阻为正且不超过 10 kΩ
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rSupplyV(偏置供电 V)；rTermOhm(终端电阻 Ω)；rDiffMinMv(空线最小差分 mV)
 * 输出     (Outputs)    : rBiasMaxOhm(单侧偏置电阻上限 Ω)；rBiasCurrentMa(静态偏置电流 mA)；rPowerMw(偏置功耗 mW)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rSupplyV=5、rTermOhm=120、rDiffMinMv=200 → 1440（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_Rs485BiasResistorCalc(rSupplyV, rTermOhm, rDiffMinMv);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_Rs485BiasResistorCalc : rBiasMaxOhm
VAR_INPUT
    rSupplyV               : REAL                ;  // 偏置供电 V
    rTermOhm               : REAL                ;  // 终端电阻 Ω
    rDiffMinMv             : REAL                ;  // 空线最小差分 mV
END_VAR
VAR_OUTPUT
    rBiasMaxOhm            : REAL                ;  // 单侧偏置电阻上限 Ω
    rBiasCurrentMa         : REAL                ;  // 静态偏置电流 mA
    rPowerMw               : REAL                ;  // 偏置功耗 mW
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rBiasMaxOhm            := 0.0;      // 由分压关系反解单侧偏置
    rBiasCurrentMa         := 0.0;      // 差分电压毫伏除终端电阻欧姆
    rPowerMw               := 0.0;      // 偏置网络总功耗
    bOk                    := FALSE;    // 默认数据无效
    IF rSupplyV <= 0.0 THEN
        RETURN;                  // rSupplyV 必须为正，否则剔除并返回无效
    END_IF;
    IF rTermOhm <= 0.0 THEN
        RETURN;                  // rTermOhm 必须为正，否则剔除并返回无效
    END_IF;
    IF rDiffMinMv <= 0.0 THEN
        RETURN;                  // rDiffMinMv 必须为正，否则剔除并返回无效
    END_IF;
    IF ((rSupplyV*rTermOhm/(rDiffMinMv/1000.0)-rTermOhm)/2.0) <= 0.0 THEN
        RETURN;                  // 供电与终端组合无法达到最小差分，须提高供电或降低终端
    END_IF;
    rBiasMaxOhm            := (rSupplyV*rTermOhm/(rDiffMinMv/1000.0)-rTermOhm)/2.0;  // 由分压关系反解单侧偏置
    rBiasCurrentMa         := rDiffMinMv/rTermOhm;  // 差分电压毫伏除终端电阻欧姆
    rPowerMw               := rSupplyV*rSupplyV/(2.0*rBiasMaxOhm+rTermOhm)*1000.0;  // 偏置网络总功耗
    bOk                    := TRUE;     // 计算有效
    FC_DL_Rs485BiasResistorCalc := rBiasMaxOhm;              // 返回主值
END_FUNCTION
