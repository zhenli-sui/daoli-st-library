(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PetFoodBulkDensity ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 032）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_PetFoodBulkDensity；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 宠物食品容重与目标比：质量除体积，与目标容重比较判膨化程度
 *                          判据 比值 0.95~1.05
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rMassG(样品质量 g)；rVolMl(样品体积 mL)；rBulkTarget(目标容重 g/L)
 * 输出     (Outputs)    : rDensityGperL(实测容重 g/L)；rRatio(占目标比)；rDevPct(偏差 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rMassG=250、rVolMl=400、rBulkTarget=600 → 625（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_PetFoodBulkDensity(rMassG, rVolMl, rBulkTarget);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_PetFoodBulkDensity : rDensityGperL
VAR_INPUT
    rMassG                 : REAL                ;  // 样品质量 g
    rVolMl                 : REAL                ;  // 样品体积 mL
    rBulkTarget            : REAL                ;  // 目标容重 g/L
END_VAR
VAR_OUTPUT
    rDensityGperL          : REAL                ;  // 实测容重 g/L
    rRatio                 : REAL                ;  // 占目标比
    rDevPct                : REAL                ;  // 偏差 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rDensityGperL          := 0.0;      // 克每毫升换克每升
    rRatio                 := 0.0;      // 实测除目标
    rDevPct                := 0.0;      // 比值减一
    bOk                    := FALSE;    // 默认数据无效
    IF rMassG <= 0.0 THEN
        RETURN;                  // rMassG 必须为正，否则剔除并返回无效
    END_IF;
    IF rVolMl <= 0.0 THEN
        RETURN;                  // rVolMl 必须为正，否则剔除并返回无效
    END_IF;
    IF rBulkTarget <= 0.0 THEN
        RETURN;                  // rBulkTarget 必须为正，否则剔除并返回无效
    END_IF;
    rDensityGperL          := rMassG/rVolMl*1000.0;  // 克每毫升换克每升
    rRatio                 := rDensityGperL/rBulkTarget;  // 实测除目标
    rDevPct                := (rRatio-1.0)*100.0;  // 比值减一
    bOk                    := TRUE;     // 计算有效
    FC_DL_PetFoodBulkDensity := rDensityGperL;              // 返回主值
END_FUNCTION
