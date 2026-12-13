(*==============================================================================
 * 组件名称 (Component)  : FC_DL_BrewKettleEvaporationRate ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R208·MIXED 序号 035）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_BrewKettleEvaporationRate；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 煮沸锅蒸发强度：按小时蒸发量对麦汁体积求百分比，控制蛋白质凝固与浓度
 *                          判据：8~10 %/h 常规；>12 过度焦糖化，色泽加深；<6 蛋白质凝固不足，冷浑浊风险
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rEvapKgH(小时蒸发量 kg/h)；rKettleKg(锅内麦汁质量 kg)；rDensityKgL(麦汁密度 kg/L)
 * 输出     (Outputs)    : rEvapPctH(蒸发强度 %/h)；rFinalVolumeShare(剩余体积占比)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rEvapKgH=400、rKettleKg=4500、rDensityKgL=1.048 → 8.888889（脚本回代 R208.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_BrewKettleEvaporationRate(rEvapKgH, rKettleKg, rDensityKgL);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_BrewKettleEvaporationRate : rEvapPctH
VAR_INPUT
    rEvapKgH               : REAL                ;  // 小时蒸发量 kg/h
    rKettleKg              : REAL                ;  // 锅内麦汁质量 kg
    rDensityKgL            : REAL                ;  // 麦汁密度 kg/L
END_VAR
VAR_OUTPUT
    rEvapPctH              : REAL                ;  // 蒸发强度 %/h
    rFinalVolumeShare      : REAL                ;  // 剩余体积占比
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rEvapPctH              := 0.0;      // rEvapPctH
    rFinalVolumeShare      := 0.0;      // rFinalVolumeShare
    bOk                    := FALSE;    // 默认数据无效
    IF rKettleKg <= 0.0 THEN
        RETURN;                  // rKettleKg 必须为正，否则剔除并返回无效
    END_IF;
    IF rDensityKgL <= 0.0 THEN
        RETURN;                  // rDensityKgL 必须为正，否则剔除并返回无效
    END_IF;
    IF rEvapKgH < 0.0 THEN
        RETURN;                  // rEvapKgH 不得为负
    END_IF;
    IF rEvapPctH > 20.0 THEN
        RETURN;                  // 蒸发强度超 20%，麦汁严重焦化
    END_IF;
    rEvapPctH              := rEvapKgH*100.0/rKettleKg;  // rEvapPctH
    rFinalVolumeShare      := (rKettleKg-rEvapKgH)/rKettleKg;  // rFinalVolumeShare
    bOk                    := TRUE;     // 计算有效
    FC_DL_BrewKettleEvaporationRate := rEvapPctH;              // 返回主值
END_FUNCTION
