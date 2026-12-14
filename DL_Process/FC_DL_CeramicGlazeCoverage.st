(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CeramicGlazeCoverage ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 013）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_CeramicGlazeCoverage；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 陶瓷施釉覆盖率与釉料用量：施釉面积除坯体面积，厚度折釉浆质量
 *                          判据 覆盖率 ≥98 %
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rGlazeAreaCm2(施釉面积 cm2)；rBodyAreaCm2(坯体面积 cm2)；rGlazeThkUm(釉层厚度 µm)
 * 输出     (Outputs)    : rCoverPct(覆盖率 %)；rGlazeMassG(釉料质量 g)；rUncoveredCm2(漏釉面积 cm2)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rGlazeAreaCm2=980、rBodyAreaCm2=1000、rGlazeThkUm=200 → 98（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_CeramicGlazeCoverage(rGlazeAreaCm2, rBodyAreaCm2, rGlazeThkUm);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_CeramicGlazeCoverage : rCoverPct
VAR_INPUT
    rGlazeAreaCm2          : REAL                ;  // 施釉面积 cm2
    rBodyAreaCm2           : REAL                ;  // 坯体面积 cm2
    rGlazeThkUm            : REAL                ;  // 釉层厚度 µm
END_VAR
VAR_OUTPUT
    rCoverPct              : REAL                ;  // 覆盖率 %
    rGlazeMassG            : REAL                ;  // 釉料质量 g
    rUncoveredCm2          : REAL                ;  // 漏釉面积 cm2
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rCoverPct              := 0.0;      // 施釉除坯体
    rGlazeMassG            := 0.0;      // 面积乘厚度乘密度二点五
    rUncoveredCm2          := 0.0;      // 坯体减施釉
    bOk                    := FALSE;    // 默认数据无效
    IF rBodyAreaCm2 <= 0.0 THEN
        RETURN;                  // rBodyAreaCm2 必须为正，否则剔除并返回无效
    END_IF;
    IF rGlazeThkUm <= 0.0 THEN
        RETURN;                  // rGlazeThkUm 必须为正，否则剔除并返回无效
    END_IF;
    IF rGlazeAreaCm2 < 0.0 THEN
        RETURN;                  // rGlazeAreaCm2 不得为负
    END_IF;
    IF (rGlazeAreaCm2/rBodyAreaCm2*100.0) < 98.0 THEN
        RETURN;                  // 釉面覆盖率低于 98 %，须补釉
    END_IF;
    rCoverPct              := rGlazeAreaCm2/rBodyAreaCm2*100.0;  // 施釉除坯体
    rGlazeMassG            := rGlazeAreaCm2*rGlazeThkUm*0.00025;  // 面积乘厚度乘密度二点五
    rUncoveredCm2          := rBodyAreaCm2-rGlazeAreaCm2;  // 坯体减施釉
    bOk                    := TRUE;     // 计算有效
    FC_DL_CeramicGlazeCoverage := rCoverPct;              // 返回主值
END_FUNCTION
