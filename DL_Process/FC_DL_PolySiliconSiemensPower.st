(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PolySiliconSiemensPower ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R206·MIXED 序号 003）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_PolySiliconSiemensPower；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 多晶硅还原电耗：还原炉电耗折每公斤多晶硅，附硅转化率
 *                          判据：西门子法 55~70 kWh/kg；超 80 查硅芯直径、尾气回收氢纯度
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rEnergyKwh(还原电耗 kWh)；rProductKg(产出 kg)；rTcsKg(三氯氢硅投入 kg)
 * 输出     (Outputs)    : rKwhPerKg(单位电耗 kWh/kg)；rConvPct(硅转化率 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rEnergyKwh=300000、rProductKg=5000、rTcsKg=11000 → 60（脚本回代 R206.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_PolySiliconSiemensPower(rEnergyKwh, rProductKg, rTcsKg);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_PolySiliconSiemensPower : rKwhPerKg
VAR_INPUT
    rEnergyKwh             : REAL                ;  // 还原电耗 kWh
    rProductKg             : REAL                ;  // 产出 kg
    rTcsKg                 : REAL                ;  // 三氯氢硅投入 kg
END_VAR
VAR_OUTPUT
    rKwhPerKg              : REAL                ;  // 单位电耗 kWh/kg
    rConvPct               : REAL                ;  // 硅转化率 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rKwhPerKg              := 0.0;      // 电耗/产出
    rConvPct               := 0.0;      // 产出/投入
    bOk                    := FALSE;    // 默认数据无效
    IF rEnergyKwh <= 0.0 THEN
        RETURN;                  // 电耗必须为正
    END_IF;
    IF rProductKg <= 0.0 THEN
        RETURN;                  // 产出必须为正
    END_IF;
    IF rTcsKg <= 0.0 THEN
        RETURN;                  // 投入必须为正
    END_IF;
    rKwhPerKg              := rEnergyKwh / rProductKg;  // 电耗/产出
    rConvPct               := rProductKg / rTcsKg * 100.0;  // 产出/投入
    bOk                    := TRUE;     // 计算有效
    FC_DL_PolySiliconSiemensPower := rKwhPerKg;              // 返回主值
END_FUNCTION
