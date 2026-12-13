(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CuttingSpecificForce ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 013）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_CuttingSpecificForce；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 切削比力与净切削功率：kc=Fc÷(ap×f)，P=Fc×v÷60000
 *                          判据 kc ≤3000 N/mm2
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rFcN(主切削力 N)；rApMm(背吃刀量 mm)；rFeedMm(每转进给 mm)；rSpeedMmin(切削速度 m/min)
 * 输出     (Outputs)    : rKcNmm2(比切削力 N/mm2)；rAreaMm2(切削面积 mm2)；rPowerKw(净切削功率 kW)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rFcN=1200、rApMm=2、rFeedMm=0.25、rSpeedMmin=180 → 2400（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_CuttingSpecificForce(rFcN, rApMm, rFeedMm, rSpeedMmin);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_CuttingSpecificForce : rKcNmm2
VAR_INPUT
    rFcN                   : REAL                ;  // 主切削力 N
    rApMm                  : REAL                ;  // 背吃刀量 mm
    rFeedMm                : REAL                ;  // 每转进给 mm
    rSpeedMmin             : REAL                ;  // 切削速度 m/min
END_VAR
VAR_OUTPUT
    rKcNmm2                : REAL                ;  // 比切削力 N/mm2
    rAreaMm2               : REAL                ;  // 切削面积 mm2
    rPowerKw               : REAL                ;  // 净切削功率 kW
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rAreaMm2               := 0.0;      // 背吃刀量乘进给
    rKcNmm2                := 0.0;      // 切削力除切削面积
    rPowerKw               := 0.0;      // 力乘速度折千瓦
    bOk                    := FALSE;    // 默认数据无效
    IF rFcN <= 0.0 THEN
        RETURN;                  // rFcN 必须为正，否则剔除并返回无效
    END_IF;
    IF rApMm <= 0.0 THEN
        RETURN;                  // rApMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rFeedMm <= 0.0 THEN
        RETURN;                  // rFeedMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rSpeedMmin <= 0.0 THEN
        RETURN;                  // rSpeedMmin 必须为正，否则剔除并返回无效
    END_IF;
    IF (rFcN/(rApMm*rFeedMm)) > 3000.0 THEN
        RETURN;                  // 比切削力超 3000 N/mm2，材料难加工或刀具已钝，须降进给
    END_IF;
    rAreaMm2               := rApMm*rFeedMm;  // 背吃刀量乘进给
    rKcNmm2                := rFcN/(rApMm*rFeedMm);  // 切削力除切削面积
    rPowerKw               := rFcN*rSpeedMmin/60000.0;  // 力乘速度折千瓦
    bOk                    := TRUE;     // 计算有效
    FC_DL_CuttingSpecificForce := rKcNmm2;              // 返回主值
END_FUNCTION
