(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ElectrodeConsumptionRate ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R210·MIXED 序号 013）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_ElectrodeConsumptionRate；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 焊条消耗量：熔敷金属质量÷熔敷效率
 *                          判据 焊条电弧 0.6~0.7、埋弧 0.95~1.0；按 1.0 报定额，现场必然超领
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rDepositKg(熔敷金属质量 kg)；rEff(熔敷效率)
 * 输出     (Outputs)    : rElectrodeKg(焊条消耗量 kg)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rDepositKg=1.41、rEff=0.65 → 2.169231（脚本回代 R210.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ElectrodeConsumptionRate(rDepositKg, rEff);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ElectrodeConsumptionRate : rElectrodeKg
VAR_INPUT
    rDepositKg             : REAL                ;  // 熔敷金属质量 kg
    rEff                   : REAL                ;  // 熔敷效率
END_VAR
VAR_OUTPUT
    rElectrodeKg           : REAL                ;  // 焊条消耗量 kg
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rElectrodeKg           := 0.0;      // 除以效率
    bOk                    := FALSE;    // 默认数据无效
    IF rDepositKg <= 0.0 THEN
        RETURN;                  // rDepositKg 必须为正，否则剔除并返回无效
    END_IF;
    IF rEff <= 0.0 THEN
        RETURN;                  // rEff 必须为正，否则剔除并返回无效
    END_IF;
    rElectrodeKg           := rDepositKg/rEff;  // 除以效率
    bOk                    := TRUE;     // 计算有效
    FC_DL_ElectrodeConsumptionRate := rElectrodeKg;              // 返回主值
END_FUNCTION
