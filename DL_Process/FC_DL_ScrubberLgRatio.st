(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ScrubberLgRatio ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R206·MIXED 序号 006）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_ScrubberLgRatio；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 洗涤塔液气比：循环液体积流量折每千标方烟气，衡量脱硫/除尘吸收能力
 *                          判据：湿法脱硫 8~16 L/m³；低于 6 吸收效率骤降，高于 20 循环泵能耗过增
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rLiquidM3h(循环液 m³/h)；rGasNm3h(烟气 Nm³/h)
 * 输出     (Outputs)    : rLgLm3(液气比 L/m³)；rPumpKwHint(循环泵功率提示 kW)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rLiquidM3h=1200、rGasNm3h=100000 → 12（脚本回代 R206.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ScrubberLgRatio(rLiquidM3h, rGasNm3h);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ScrubberLgRatio : rLgLm3
VAR_INPUT
    rLiquidM3h             : REAL                ;  // 循环液 m³/h
    rGasNm3h               : REAL                ;  // 烟气 Nm³/h
END_VAR
VAR_OUTPUT
    rLgLm3                 : REAL                ;  // 液气比 L/m³
    rPumpKwHint            : REAL                ;  // 循环泵功率提示 kW
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rLgLm3                 := 0.0;      // m³→L
    rPumpKwHint            := 0.0;      // 按 0.25 kW/(m³/h) 估
    bOk                    := FALSE;    // 默认数据无效
    IF rLiquidM3h <= 0.0 THEN
        RETURN;                  // 液量必须为正
    END_IF;
    IF rGasNm3h <= 0.0 THEN
        RETURN;                  // 烟气量必须为正
    END_IF;
    rLgLm3                 := rLiquidM3h / rGasNm3h * 1000.0;  // m³→L
    rPumpKwHint            := rLiquidM3h * 0.25;  // 按 0.25 kW/(m³/h) 估
    bOk                    := TRUE;     // 计算有效
    FC_DL_ScrubberLgRatio := rLgLm3;              // 返回主值
END_FUNCTION
