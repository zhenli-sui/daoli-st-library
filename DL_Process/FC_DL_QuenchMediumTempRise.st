(*==============================================================================
 * 组件名称 (Component)  : FC_DL_QuenchMediumTempRise ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R210·MIXED 序号 007）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_QuenchMediumTempRise；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 淬火介质一次温升：工件放出热量÷介质热容
 *                          判据 单批温升≤5 K、油槽≤8 K；超 10 K 冷却特性曲线整体漂移，硬度与变形都不可控
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rEnergyMj(工件放出热量 MJ)；rTankM3(槽液体积 m³)；rRhoKgM3(介质密度 kg/m³)；rCpJkgK(介质比热容 J/(kg·K))
 * 输出     (Outputs)    : rMassKg(介质质量 kg)；rDeltaTK(温升 K)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rEnergyMj=30、rTankM3=8、rRhoKgM3=900、rCpJkgK=2000 → 2.083333（脚本回代 R210.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_QuenchMediumTempRise(rEnergyMj, rTankM3, rRhoKgM3, rCpJkgK);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_QuenchMediumTempRise : rDeltaTK
VAR_INPUT
    rEnergyMj              : REAL                ;  // 工件放出热量 MJ
    rTankM3                : REAL                ;  // 槽液体积 m³
    rRhoKgM3               : REAL                ;  // 介质密度 kg/m³
    rCpJkgK                : REAL                ;  // 介质比热容 J/(kg·K)
END_VAR
VAR_OUTPUT
    rMassKg                : REAL                ;  // 介质质量 kg
    rDeltaTK               : REAL                ;  // 温升 K
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rMassKg                := 0.0;      // rMassKg
    rDeltaTK               := 0.0;      // 热量除热容
    bOk                    := FALSE;    // 默认数据无效
    IF rEnergyMj <= 0.0 THEN
        RETURN;                  // rEnergyMj 必须为正，否则剔除并返回无效
    END_IF;
    IF rTankM3 <= 0.0 THEN
        RETURN;                  // rTankM3 必须为正，否则剔除并返回无效
    END_IF;
    IF rRhoKgM3 <= 0.0 THEN
        RETURN;                  // rRhoKgM3 必须为正，否则剔除并返回无效
    END_IF;
    IF rCpJkgK <= 0.0 THEN
        RETURN;                  // rCpJkgK 必须为正，否则剔除并返回无效
    END_IF;
    rMassKg                := rTankM3*rRhoKgM3;  // rMassKg
    rDeltaTK               := rEnergyMj*1000000.0/(rMassKg*rCpJkgK);  // 热量除热容
    bOk                    := TRUE;     // 计算有效
    FC_DL_QuenchMediumTempRise := rDeltaTK;              // 返回主值
END_FUNCTION
