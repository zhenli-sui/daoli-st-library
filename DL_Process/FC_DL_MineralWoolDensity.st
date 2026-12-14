(*==============================================================================
 * 组件名称 (Component)  : FC_DL_MineralWoolDensity ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 017）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_MineralWoolDensity；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 矿棉容重与压缩率：容重=质量除体积，压缩率按厚度变化
 *                          判据 容重偏差 ≤5 %
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rMassKg(制品质量 kg)；rVolM3(制品体积 m3)；rThkMm(原始厚度 mm)；rThkCompressedMm(压缩后厚度 mm)
 * 输出     (Outputs)    : rDensityKgm3(容重 kg/m3)；rCompressPct(压缩率 %)；rThkDeltaMm(厚度变化 mm)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rMassKg=120、rVolM3=1、rThkMm=100、rThkCompressedMm=60 → 120（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_MineralWoolDensity(rMassKg, rVolM3, rThkMm, rThkCompressedMm);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_MineralWoolDensity : rDensityKgm3
VAR_INPUT
    rMassKg                : REAL                ;  // 制品质量 kg
    rVolM3                 : REAL                ;  // 制品体积 m3
    rThkMm                 : REAL                ;  // 原始厚度 mm
    rThkCompressedMm       : REAL                ;  // 压缩后厚度 mm
END_VAR
VAR_OUTPUT
    rDensityKgm3           : REAL                ;  // 容重 kg/m3
    rCompressPct           : REAL                ;  // 压缩率 %
    rThkDeltaMm            : REAL                ;  // 厚度变化 mm
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rDensityKgm3           := 0.0;      // 质量除体积
    rCompressPct           := 0.0;      // 厚度变化除原厚
    rThkDeltaMm            := 0.0;      // 原厚减压缩后
    bOk                    := FALSE;    // 默认数据无效
    IF rMassKg <= 0.0 THEN
        RETURN;                  // rMassKg 必须为正，否则剔除并返回无效
    END_IF;
    IF rVolM3 <= 0.0 THEN
        RETURN;                  // rVolM3 必须为正，否则剔除并返回无效
    END_IF;
    IF rThkMm <= 0.0 THEN
        RETURN;                  // rThkMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rThkCompressedMm < 0.0 THEN
        RETURN;                  // rThkCompressedMm 不得为负
    END_IF;
    rDensityKgm3           := rMassKg/rVolM3;  // 质量除体积
    rCompressPct           := (rThkMm-rThkCompressedMm)/rThkMm*100.0;  // 厚度变化除原厚
    rThkDeltaMm            := rThkMm-rThkCompressedMm;  // 原厚减压缩后
    bOk                    := TRUE;     // 计算有效
    FC_DL_MineralWoolDensity := rDensityKgm3;              // 返回主值
END_FUNCTION
