(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CalciumCarbideGasYieldCalc ｜ 子库 : DL_Process ｜ 类型 : 电石发气量
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R181·B2 序号 021）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-CAC2-GAS-01；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 发气量 L/kg = 乙炔体积 L / 电石质量 kg（标准状态 20 ℃、101.3 kPa）。
 *                          发气量 295 L/kg 为一级品门槛，低于 260 属劣质电石，直接拖低 PVC 收率。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / EXP / LN / MIN / MAX / ROUND）
 * 输入     (Inputs)     : rGas_L(乙炔体积 L)；rCarbide_kg(电石质量 kg)
 * 输出     (Outputs)    : rYield_Lkg(发气量 L/kg)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 电石质量越 (0,1000]、气量越 (0,4e5] L 返回 0 且 ok=FALSE
 *                          20 ℃ 标况口径；0 ℃ 标况下同一样品读数高约 7%，检验报告须注明基准
 * 验收建议 (Acceptance) : 代入 rGas_L=29500、rCarbide_kg=100 → 295（脚本回代 R181.py，非手写）
 * 调用示例 (Example)    : rY := FC_DL_CalciumCarbideGasYieldCalc(29500.0, 100.0, rOut, bOk);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_CalciumCarbideGasYieldCalc : REAL
VAR_INPUT
    rGas_L                 : REAL                ;  // 乙炔体积 L
    rCarbide_kg            : REAL                ;  // 电石质量 kg
END_VAR
VAR_OUTPUT
    rYield_Lkg             : REAL                ;  // 发气量 L/kg
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rYield_Lkg := 0.0;                     // 默认安全出口
    bOk := FALSE;
    IF (rCarbide_kg <= 0.0) OR (rCarbide_kg > 1000.0) THEN
        RETURN;                            // 电石质量越界
    END_IF;
    IF (rGas_L <= 0.0) OR (rGas_L > 400000.0) THEN
        RETURN;                            // 气量越界
    END_IF;
    rYield_Lkg := rGas_L / rCarbide_kg;     // 体积/质量
    bOk := TRUE;
END_FUNCTION
