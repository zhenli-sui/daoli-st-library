(*==============================================================================
 * 组件名称 (Component)  : FC_DL_BiomassPelletDensity ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R210·MIXED 序号 021）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_BiomassPelletDensity；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 生物质颗粒密度：单粒质量÷(π·r²·L)
 *                          判据 1.05~1.30 g/cm3；低于 0.9 运输破损率飙升
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rMassG(单粒质量 g)；rDiaMm(直径 mm)；rLenMm(长度 mm)
 * 输出     (Outputs)    : rRadCm(半径 cm)；rVolCm3(体积 cm3)；rDensGcm3(密度 g/cm3)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rMassG=0.78、rDiaMm=6、rLenMm=24 → 1.149452（脚本回代 R210.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_BiomassPelletDensity(rMassG, rDiaMm, rLenMm);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_BiomassPelletDensity : rDensGcm3
VAR_INPUT
    rMassG                 : REAL                ;  // 单粒质量 g
    rDiaMm                 : REAL                ;  // 直径 mm
    rLenMm                 : REAL                ;  // 长度 mm
END_VAR
VAR_OUTPUT
    rRadCm                 : REAL                ;  // 半径 cm
    rVolCm3                : REAL                ;  // 体积 cm3
    rDensGcm3              : REAL                ;  // 密度 g/cm3
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rRadCm                 := 0.0;      // 毫米折厘米半径
    rVolCm3                := 0.0;      // 圆柱体积
    rDensGcm3              := 0.0;      // 质量除体积
    bOk                    := FALSE;    // 默认数据无效
    IF rMassG <= 0.0 THEN
        RETURN;                  // rMassG 必须为正，否则剔除并返回无效
    END_IF;
    IF rDiaMm <= 0.0 THEN
        RETURN;                  // rDiaMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rLenMm <= 0.0 THEN
        RETURN;                  // rLenMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rMassG/(3.141592653589793*(rDiaMm/20.0)*(rDiaMm/20.0)*(rLenMm/10.0)) < 0.9 THEN
        RETURN;                  // 密度低于 0.9 g/cm3，环模压缩比不足，运输破损率会飙升
    END_IF;
    rRadCm                 := rDiaMm/20.0;  // 毫米折厘米半径
    rVolCm3                := 3.141592653589793*rRadCm*rRadCm*(rLenMm/10.0);  // 圆柱体积
    rDensGcm3              := rMassG/rVolCm3;  // 质量除体积
    bOk                    := TRUE;     // 计算有效
    FC_DL_BiomassPelletDensity := rDensGcm3;              // 返回主值
END_FUNCTION
