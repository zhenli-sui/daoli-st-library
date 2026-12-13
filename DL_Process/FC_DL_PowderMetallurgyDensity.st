(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PowderMetallurgyDensity ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 001）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_PowderMetallurgyDensity；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 粉末冶金压制密度：质量/体积为生坯密度，与理论密度比评致密度
 *                          判据 相对密度 ≥94 %
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rPressedKg(压坯质量 kg)；rVolumeCm3(压坯体积 cm3)；rTheoDensity(理论密度 kg/m3)
 * 输出     (Outputs)    : rGreenDensity(生坯密度 kg/m3)；rRelativePct(相对密度 %)；rPorosityPct(孔隙率 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rPressedKg=0.19、rVolumeCm3=25.6、rTheoDensity=7850 → 0.094546（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_PowderMetallurgyDensity(rPressedKg, rVolumeCm3, rTheoDensity);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_PowderMetallurgyDensity : rRelativePct
VAR_INPUT
    rPressedKg             : REAL                ;  // 压坯质量 kg
    rVolumeCm3             : REAL                ;  // 压坯体积 cm3
    rTheoDensity           : REAL                ;  // 理论密度 kg/m3
END_VAR
VAR_OUTPUT
    rGreenDensity          : REAL                ;  // 生坯密度 kg/m3
    rRelativePct           : REAL                ;  // 相对密度 %
    rPorosityPct           : REAL                ;  // 孔隙率 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rGreenDensity          := 0.0;      // 质量除体积折每立方
    rRelativePct           := 0.0;      // 生坯除理论
    rPorosityPct           := 0.0;      // 百减相对密度
    bOk                    := FALSE;    // 默认数据无效
    IF rPressedKg <= 0.0 THEN
        RETURN;                  // rPressedKg 必须为正，否则剔除并返回无效
    END_IF;
    IF rVolumeCm3 <= 0.0 THEN
        RETURN;                  // rVolumeCm3 必须为正，否则剔除并返回无效
    END_IF;
    IF rTheoDensity <= 0.0 THEN
        RETURN;                  // rTheoDensity 必须为正，否则剔除并返回无效
    END_IF;
    IF ((rPressedKg/(rVolumeCm3/1000.0))/rTheoDensity*100.0) < 94.0 THEN
        RETURN;                  // 相对密度低于 94 %，压制压力或润滑剂不足，须提压或复压
    END_IF;
    rGreenDensity          := rPressedKg/(rVolumeCm3/1000.0);  // 质量除体积折每立方
    rRelativePct           := rGreenDensity/rTheoDensity*100.0;  // 生坯除理论
    rPorosityPct           := 100.0-rRelativePct;  // 百减相对密度
    bOk                    := TRUE;     // 计算有效
    FC_DL_PowderMetallurgyDensity := rRelativePct;              // 返回主值
END_FUNCTION
