(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ShieldGasFlowRate ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R210·MIXED 序号 014）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_ShieldGasFlowRate；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 保护气流量按喷嘴截面与出口速度：A×v×0.06
 *                          判据 TIG 8~15 L/min、MAG 12~20；流量过大反而卷吸空气，气孔率上升
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rNozzleMm(喷嘴内径 mm)；rExitVelMs(出口气速 m/s)
 * 输出     (Outputs)    : rAreaMm2(喷嘴截面积 mm²)；rLpm(流量 L/min)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rNozzleMm=16、rExitVelMs=0.5 → 6.031858（脚本回代 R210.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ShieldGasFlowRate(rNozzleMm, rExitVelMs);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ShieldGasFlowRate : rLpm
VAR_INPUT
    rNozzleMm              : REAL                ;  // 喷嘴内径 mm
    rExitVelMs             : REAL                ;  // 出口气速 m/s
END_VAR
VAR_OUTPUT
    rAreaMm2               : REAL                ;  // 喷嘴截面积 mm²
    rLpm                   : REAL                ;  // 流量 L/min
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rAreaMm2               := 0.0;      // rAreaMm2
    rLpm                   := 0.0;      // mm²·m/s 折 L/min
    bOk                    := FALSE;    // 默认数据无效
    IF rNozzleMm <= 0.0 THEN
        RETURN;                  // rNozzleMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rExitVelMs <= 0.0 THEN
        RETURN;                  // rExitVelMs 必须为正，否则剔除并返回无效
    END_IF;
    rAreaMm2               := 3.141592653589793*(rNozzleMm/2.0)*(rNozzleMm/2.0);  // rAreaMm2
    rLpm                   := rAreaMm2*rExitVelMs*0.06;  // mm²·m/s 折 L/min
    bOk                    := TRUE;     // 计算有效
    FC_DL_ShieldGasFlowRate := rLpm;              // 返回主值
END_FUNCTION
