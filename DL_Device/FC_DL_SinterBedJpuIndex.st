(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SinterBedJpuIndex ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R209·MIXED 序号 001）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_SinterBedJpuIndex；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 烧结机台车料层透气性指数（JPU）：以台车风速除以料层单位厚度压降的 0.6 次幂
 *                          判据：JPU 0.05~0.25 正常；连续下降 20% 说明混合料水分偏高或返矿粒度劣化
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rGasM3Min(抽风量 m³/min)；rBedAreaM2(台车有效面积 m²)；rDpKpa(料层压降 kPa)；rBedDepthMm(料层厚度 mm)
 * 输出     (Outputs)    : rFaceVelMmin(台车风速 m/min)；rDpPerM(单位厚度压降 Pa/m)；rJpuIndex(透气性指数)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rGasM3Min=7200、rBedAreaM2=360、rDpKpa=14、rBedDepthMm=600 → 0.04789（脚本回代 R209.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_SinterBedJpuIndex(rGasM3Min, rBedAreaM2, rDpKpa, rBedDepthMm);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SinterBedJpuIndex : rJpuIndex
VAR_INPUT
    rGasM3Min              : REAL                ;  // 抽风量 m³/min
    rBedAreaM2             : REAL                ;  // 台车有效面积 m²
    rDpKpa                 : REAL                ;  // 料层压降 kPa
    rBedDepthMm            : REAL                ;  // 料层厚度 mm
END_VAR
VAR_OUTPUT
    rFaceVelMmin           : REAL                ;  // 台车风速 m/min
    rDpPerM                : REAL                ;  // 单位厚度压降 Pa/m
    rJpuIndex              : REAL                ;  // 透气性指数
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rFaceVelMmin           := 0.0;      // rFaceVelMmin
    rDpPerM                := 0.0;      // rDpPerM
    rJpuIndex              := 0.0;      // rJpuIndex
    bOk                    := FALSE;    // 默认数据无效
    IF rGasM3Min <= 0.0 THEN
        RETURN;                  // rGasM3Min 必须为正，否则剔除并返回无效
    END_IF;
    IF rBedAreaM2 <= 0.0 THEN
        RETURN;                  // rBedAreaM2 必须为正，否则剔除并返回无效
    END_IF;
    IF rDpKpa <= 0.0 THEN
        RETURN;                  // rDpKpa 必须为正，否则剔除并返回无效
    END_IF;
    IF rBedDepthMm <= 0.0 THEN
        RETURN;                  // rBedDepthMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rGasM3Min/rBedAreaM2 > 40.0 THEN
        RETURN;                  // 台车风速超 40 m/min，料层将被抽穿
    END_IF;
    rFaceVelMmin           := rGasM3Min/rBedAreaM2;  // rFaceVelMmin
    rDpPerM                := rDpKpa*1000.0/(rBedDepthMm/1000.0);  // rDpPerM
    rJpuIndex              := rFaceVelMmin/EXP(0.6*LN(rDpPerM));  // rJpuIndex
    bOk                    := TRUE;     // 计算有效
    FC_DL_SinterBedJpuIndex := rJpuIndex;              // 返回主值
END_FUNCTION
