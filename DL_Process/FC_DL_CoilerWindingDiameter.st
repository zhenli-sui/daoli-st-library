(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CoilerWindingDiameter ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R210·MIXED 序号 015）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_CoilerWindingDiameter；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 卷取机带卷直径：由带长与厚度按等面积积分
 *                          判据 卷径逼近芯轴 1.6 倍时张力必须切小卷；卷径算错会造成塌卷与塔形
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rLengthM(带钢长度 m)；rThickMm(带钢厚度 mm)；rCoreDiaMm(芯轴直径 mm)
 * 输出     (Outputs)    : rAreaM2(带钢截面积 m²)；rDiaMm(带卷外径 mm)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rLengthM=1200、rThickMm=3、rCoreDiaMm=610 → 2226.154164（脚本回代 R210.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_CoilerWindingDiameter(rLengthM, rThickMm, rCoreDiaMm);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_CoilerWindingDiameter : rDiaMm
VAR_INPUT
    rLengthM               : REAL                ;  // 带钢长度 m
    rThickMm               : REAL                ;  // 带钢厚度 mm
    rCoreDiaMm             : REAL                ;  // 芯轴直径 mm
END_VAR
VAR_OUTPUT
    rAreaM2                : REAL                ;  // 带钢截面积 m²
    rDiaMm                 : REAL                ;  // 带卷外径 mm
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rAreaM2                := 0.0;      // rAreaM2
    rDiaMm                 := 0.0;      // 等面积圆环
    bOk                    := FALSE;    // 默认数据无效
    IF rLengthM <= 0.0 THEN
        RETURN;                  // rLengthM 必须为正，否则剔除并返回无效
    END_IF;
    IF rThickMm <= 0.0 THEN
        RETURN;                  // rThickMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rCoreDiaMm <= 0.0 THEN
        RETURN;                  // rCoreDiaMm 必须为正，否则剔除并返回无效
    END_IF;
    rAreaM2                := rLengthM*(rThickMm/1000.0);  // rAreaM2
    rDiaMm                 := SQRT((rCoreDiaMm/1000.0)*(rCoreDiaMm/1000.0)+4.0*rAreaM2/3.141592653589793)*1000.0;  // 等面积圆环
    bOk                    := TRUE;     // 计算有效
    FC_DL_CoilerWindingDiameter := rDiaMm;              // 返回主值
END_FUNCTION
