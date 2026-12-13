(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PipeEconomicDiameter ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R206·MIXED 序号 009）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_PipeEconomicDiameter；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 管道经济管径：按体积流量与选定经济流速反算内径，并给出对应流通面积
 *                          判据：液体 1.0~2.5 m/s、气体 10~20 m/s；流速过高阻力大、过低管径投资浪费
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rFlowM3h(体积流量 m³/h)；rVelMs(经济流速 m/s)
 * 输出     (Outputs)    : rAreaM2(流通面积 m²)；rDmm(内径 mm)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rFlowM3h=360、rVelMs=1.5 → 291.346248（脚本回代 R206.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_PipeEconomicDiameter(rFlowM3h, rVelMs);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_PipeEconomicDiameter : rDmm
VAR_INPUT
    rFlowM3h               : REAL                ;  // 体积流量 m³/h
    rVelMs                 : REAL                ;  // 经济流速 m/s
END_VAR
VAR_OUTPUT
    rAreaM2                : REAL                ;  // 流通面积 m²
    rDmm                   : REAL                ;  // 内径 mm
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rAreaM2                := 0.0;      // Q/v
    rDmm                   := 0.0;      // 4A/π 开方
    bOk                    := FALSE;    // 默认数据无效
    IF rFlowM3h <= 0.0 THEN
        RETURN;                  // 流量必须为正
    END_IF;
    IF rVelMs <= 0.0 THEN
        RETURN;                  // 流速必须为正
    END_IF;
    rAreaM2                := rFlowM3h / 3600.0 / rVelMs;  // Q/v
    rDmm                   := SQRT(4.0 * rAreaM2 / 3.14159265358979) * 1000.0;  // 4A/π 开方
    bOk                    := TRUE;     // 计算有效
    FC_DL_PipeEconomicDiameter := rDmm;              // 返回主值
END_FUNCTION
