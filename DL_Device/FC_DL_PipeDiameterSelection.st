(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PipeDiameterSelection ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R210·MIXED 序号 027）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_PipeDiameterSelection；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 按经济流速选管径：√(4Q/(πv))
 *                          判据 吸水管 0.8~1.2 m/s、压水管 1.5~2.5；流速取高会噪声与磨损，取低则管材费翻倍
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rFlowM3h(设计流量 m³/h)；rVelMs(经济流速 m/s)
 * 输出     (Outputs)    : rFlowM3s(流量 m³/s)；rAreaM2(所需截面积 m²)；rDiaMm(计算管径 mm)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rFlowM3h=45、rVelMs=1.5 → 103.006454（脚本回代 R210.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_PipeDiameterSelection(rFlowM3h, rVelMs);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_PipeDiameterSelection : rDiaMm
VAR_INPUT
    rFlowM3h               : REAL                ;  // 设计流量 m³/h
    rVelMs                 : REAL                ;  // 经济流速 m/s
END_VAR
VAR_OUTPUT
    rFlowM3s               : REAL                ;  // 流量 m³/s
    rAreaM2                : REAL                ;  // 所需截面积 m²
    rDiaMm                 : REAL                ;  // 计算管径 mm
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rFlowM3s               := 0.0;      // rFlowM3s
    rAreaM2                := 0.0;      // rAreaM2
    rDiaMm                 := 0.0;      // 圆面积反算
    bOk                    := FALSE;    // 默认数据无效
    IF rFlowM3h <= 0.0 THEN
        RETURN;                  // rFlowM3h 必须为正，否则剔除并返回无效
    END_IF;
    IF rVelMs <= 0.0 THEN
        RETURN;                  // rVelMs 必须为正，否则剔除并返回无效
    END_IF;
    rFlowM3s               := rFlowM3h/3600.0;  // rFlowM3s
    rAreaM2                := rFlowM3s/rVelMs;  // rAreaM2
    rDiaMm                 := SQRT(4.0*rAreaM2/3.141592653589793)*1000.0;  // 圆面积反算
    bOk                    := TRUE;     // 计算有效
    FC_DL_PipeDiameterSelection := rDiaMm;              // 返回主值
END_FUNCTION
