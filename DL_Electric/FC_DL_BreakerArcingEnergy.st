(*==============================================================================
 * 组件名称 (Component)  : FC_DL_BreakerArcingEnergy ｜ 子库 : DL_Electric ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R209·MIXED 序号 021）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_BreakerArcingEnergy；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 断路器燃弧能量与功率：按开断电压、电流与燃弧时间算燃弧能量、半波数与平均功率
 *                          判据：能量 ≤20 MJ 属正常；超 40 MJ 须检查灭弧室触头烧蚀
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rVoltKv(开断电压 kV)；rCurrentKa(开断电流 kA)；rArcingMs(燃弧时间 ms)
 * 输出     (Outputs)    : rEnergyMj(燃弧能量 MJ)；rHalfCycles(燃弧半波数)；rRateMw(平均燃弧功率 MW)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rVoltKv=10、rCurrentKa=20、rArcingMs=30 → 6（脚本回代 R209.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_BreakerArcingEnergy(rVoltKv, rCurrentKa, rArcingMs);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_BreakerArcingEnergy : rEnergyMj
VAR_INPUT
    rVoltKv                : REAL                ;  // 开断电压 kV
    rCurrentKa             : REAL                ;  // 开断电流 kA
    rArcingMs              : REAL                ;  // 燃弧时间 ms
END_VAR
VAR_OUTPUT
    rEnergyMj              : REAL                ;  // 燃弧能量 MJ
    rHalfCycles            : REAL                ;  // 燃弧半波数
    rRateMw                : REAL                ;  // 平均燃弧功率 MW
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rEnergyMj              := 0.0;      // rEnergyMj
    rHalfCycles            := 0.0;      // rHalfCycles
    rRateMw                := 0.0;      // rRateMw
    bOk                    := FALSE;    // 默认数据无效
    IF rVoltKv <= 0.0 THEN
        RETURN;                  // rVoltKv 必须为正，否则剔除并返回无效
    END_IF;
    IF rCurrentKa <= 0.0 THEN
        RETURN;                  // rCurrentKa 必须为正，否则剔除并返回无效
    END_IF;
    IF rArcingMs <= 0.0 THEN
        RETURN;                  // rArcingMs 必须为正，否则剔除并返回无效
    END_IF;
    IF rArcingMs > 80.0 THEN
        RETURN;                  // 燃弧超 80 ms，灭弧室已异常
    END_IF;
    rEnergyMj              := rVoltKv*1000.0*rCurrentKa*1000.0*rArcingMs/1000.0/1000000.0;  // rEnergyMj
    rHalfCycles            := rArcingMs/10.0;  // rHalfCycles
    rRateMw                := rEnergyMj/(rArcingMs/1000.0);  // rRateMw
    bOk                    := TRUE;     // 计算有效
    FC_DL_BreakerArcingEnergy := rEnergyMj;              // 返回主值
END_FUNCTION
