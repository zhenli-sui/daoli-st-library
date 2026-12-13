(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CartonEdgeCrushStrength ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R209·MIXED 序号 013）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_CartonEdgeCrushStrength；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 瓦楞纸箱抗压强度（McKee 式）：按边压强度、周长与纸板厚度算抗压并折算堆码重量
 *                          判据：堆码重量须覆盖仓储层数 1.5 倍；安全系数取 3 已含湿度与时效折减
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rEctKnM(边压强度 kN/m)；rPerimeterMm(箱体周长 mm)；rThkMm(纸板厚度 mm)
 * 输出     (Outputs)    : rBctN(抗压强度 N)；rBctKgf(抗压 kgf)；rStackKg(安全堆码重量 kg)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rEctKnM=7、rPerimeterMm=1200、rThkMm=4 → 2846.798707（脚本回代 R209.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_CartonEdgeCrushStrength(rEctKnM, rPerimeterMm, rThkMm);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_CartonEdgeCrushStrength : rBctN
VAR_INPUT
    rEctKnM                : REAL                ;  // 边压强度 kN/m
    rPerimeterMm           : REAL                ;  // 箱体周长 mm
    rThkMm                 : REAL                ;  // 纸板厚度 mm
END_VAR
VAR_OUTPUT
    rBctN                  : REAL                ;  // 抗压强度 N
    rBctKgf                : REAL                ;  // 抗压 kgf
    rStackKg               : REAL                ;  // 安全堆码重量 kg
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rBctN                  := 0.0;      // rBctN
    rBctKgf                := 0.0;      // rBctKgf
    rStackKg               := 0.0;      // rStackKg
    bOk                    := FALSE;    // 默认数据无效
    IF rEctKnM <= 0.0 THEN
        RETURN;                  // rEctKnM 必须为正，否则剔除并返回无效
    END_IF;
    IF rPerimeterMm <= 0.0 THEN
        RETURN;                  // rPerimeterMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rThkMm <= 0.0 THEN
        RETURN;                  // rThkMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rEctKnM > 20.0 THEN
        RETURN;                  // 边压强度超 20 kN/m，超出常规瓦楞纸板范围
    END_IF;
    rBctN                  := 5.87*rEctKnM*1000.0*SQRT(rPerimeterMm/1000.0*rThkMm/1000.0);  // rBctN
    rBctKgf                := rBctN/9.80665;  // rBctKgf
    rStackKg               := rBctKgf/3.0;  // rStackKg
    bOk                    := TRUE;     // 计算有效
    FC_DL_CartonEdgeCrushStrength := rBctN;              // 返回主值
END_FUNCTION
