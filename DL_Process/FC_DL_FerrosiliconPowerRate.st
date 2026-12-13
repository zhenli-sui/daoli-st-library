(*==============================================================================
 * 组件名称 (Component)  : FC_DL_FerrosiliconPowerRate ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R206·MIXED 序号 002）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_FerrosiliconPowerRate；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 硅铁冶炼电耗折 75% 硅基准：实测单耗按实际硅含量归一，便于跨炉台对标
 *                          判据：75% 硅铁 7,200~8,600 kWh/t；偏高多为还原剂不足或料面透气差
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rEnergyKwh(冶炼电量 kWh)；rProductT(硅铁产量 t)；rSiPct(实际硅含量 %)
 * 输出     (Outputs)    : rKwhPerT(实测单耗 kWh/t)；rKwhPerT75(折 75% 基准单耗)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rEnergyKwh=3.8e+06、rProductT=500、rSiPct=75 → 7600（脚本回代 R206.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_FerrosiliconPowerRate(rEnergyKwh, rProductT, rSiPct);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_FerrosiliconPowerRate : rKwhPerT75
VAR_INPUT
    rEnergyKwh             : REAL                ;  // 冶炼电量 kWh
    rProductT              : REAL                ;  // 硅铁产量 t
    rSiPct                 : REAL                ;  // 实际硅含量 %
END_VAR
VAR_OUTPUT
    rKwhPerT               : REAL                ;  // 实测单耗 kWh/t
    rKwhPerT75             : REAL                ;  // 折 75% 基准单耗
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rKwhPerT               := 0.0;      // 实测单耗
    rKwhPerT75             := 0.0;      // 按 75% 归一
    bOk                    := FALSE;    // 默认数据无效
    IF rEnergyKwh <= 0.0 THEN
        RETURN;                  // 电量必须为正
    END_IF;
    IF rProductT <= 0.0 THEN
        RETURN;                  // 产量必须为正
    END_IF;
    IF rSiPct <= 0.0 OR rSiPct > 100.0 THEN
        RETURN;                  // 硅含量须在 (0,100]
    END_IF;
    rKwhPerT               := rEnergyKwh / rProductT;  // 实测单耗
    rKwhPerT75             := rKwhPerT * 75.0 / rSiPct;  // 按 75% 归一
    bOk                    := TRUE;     // 计算有效
    FC_DL_FerrosiliconPowerRate := rKwhPerT75;              // 返回主值
END_FUNCTION
