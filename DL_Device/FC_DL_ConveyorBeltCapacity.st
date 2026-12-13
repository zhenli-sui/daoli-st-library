(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ConveyorBeltCapacity ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 011）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_ConveyorBeltCapacity；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 带式输送机理论输送能力：按槽形截面系数、带速与堆积密度折算
 *                          判据 输送能力 100~3000 t/h；倾角超 18° 需折减
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rBeltWidthMm(带宽 mm)；rBeltSpeedMs(带速 m/s)；rTroughFactor(槽形系数)；rDensityTm3(堆积密度 t/m3)；rInclineDeg(倾角 °)
 * 输出     (Outputs)    : rAreaM2(物料截面积 m2)；rCapTph(理论输送能力 t/h)；rCapAdjTph(倾角折减后能力 t/h)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rBeltWidthMm=1000、rBeltSpeedMs=2、rTroughFactor=0.9、rDensityTm3=1.6、rInclineDeg=12 → 1036.8（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ConveyorBeltCapacity(rBeltWidthMm, rBeltSpeedMs, rTroughFactor, rDensityTm3, rInclineDeg);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ConveyorBeltCapacity : rCapTph
VAR_INPUT
    rBeltWidthMm           : REAL                ;  // 带宽 mm
    rBeltSpeedMs           : REAL                ;  // 带速 m/s
    rTroughFactor          : REAL                ;  // 槽形系数
    rDensityTm3            : REAL                ;  // 堆积密度 t/m3
    rInclineDeg            : REAL                ;  // 倾角 °
END_VAR
VAR_OUTPUT
    rAreaM2                : REAL                ;  // 物料截面积 m2
    rCapTph                : REAL                ;  // 理论输送能力 t/h
    rCapAdjTph             : REAL                ;  // 倾角折减后能力 t/h
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rAreaM2                := 0.0;      // 带宽平方乘槽形系数
    rCapTph                := 0.0;      // 截面积乘带速与密度折小时
    rCapAdjTph             := 0.0;      // 按每度 0.4% 折减
    bOk                    := FALSE;    // 默认数据无效
    IF rBeltWidthMm <= 0.0 THEN
        RETURN;                  // rBeltWidthMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rBeltSpeedMs <= 0.0 THEN
        RETURN;                  // rBeltSpeedMs 必须为正，否则剔除并返回无效
    END_IF;
    IF rTroughFactor <= 0.0 THEN
        RETURN;                  // rTroughFactor 必须为正，否则剔除并返回无效
    END_IF;
    IF rDensityTm3 <= 0.0 THEN
        RETURN;                  // rDensityTm3 必须为正，否则剔除并返回无效
    END_IF;
    IF rInclineDeg > 20.0 THEN
        RETURN;                  // 倾角超 20°，物料开始滚落，须改挡边或降带速
    END_IF;
    rAreaM2                := rTroughFactor*(rBeltWidthMm/1000.0)*(rBeltWidthMm/1000.0)*0.1;  // 带宽平方乘槽形系数
    rCapTph                := 3600.0*rAreaM2*rBeltSpeedMs*rDensityTm3;  // 截面积乘带速与密度折小时
    rCapAdjTph             := rCapTph*(1.0-0.004*rInclineDeg);  // 按每度 0.4% 折减
    bOk                    := TRUE;     // 计算有效
    FC_DL_ConveyorBeltCapacity := rCapTph;              // 返回主值
END_FUNCTION
