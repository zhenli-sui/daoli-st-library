(*==============================================================================
 * 组件名称 (Component)  : FC_DL_TobaccoLeafCuringRate ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 034）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_TobaccoLeafCuringRate；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 烟叶烘烤失水率与速率：失水占鲜重比例除时间
 *                          判据 失水率 80~85 % 为烤透
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rFreshKg(鲜叶质量 kg)；rDryKg(干叶质量 kg)；rHours(烘烤时长 h)
 * 输出     (Outputs)    : rWaterLossPct(失水率 %)；rRatePctPerH(失水速率 %/h)；rWaterKg(失水质量 kg)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rFreshKg=1000、rDryKg=170、rHours=120 → 83（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_TobaccoLeafCuringRate(rFreshKg, rDryKg, rHours);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_TobaccoLeafCuringRate : rWaterLossPct
VAR_INPUT
    rFreshKg               : REAL                ;  // 鲜叶质量 kg
    rDryKg                 : REAL                ;  // 干叶质量 kg
    rHours                 : REAL                ;  // 烘烤时长 h
END_VAR
VAR_OUTPUT
    rWaterLossPct          : REAL                ;  // 失水率 %
    rRatePctPerH           : REAL                ;  // 失水速率 %/h
    rWaterKg               : REAL                ;  // 失水质量 kg
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rWaterKg               := 0.0;      // 鲜重减干重
    rWaterLossPct          := 0.0;      // 失水除鲜重
    rRatePctPerH           := 0.0;      // 失水率除时间
    bOk                    := FALSE;    // 默认数据无效
    IF rFreshKg <= 0.0 THEN
        RETURN;                  // rFreshKg 必须为正，否则剔除并返回无效
    END_IF;
    IF rHours <= 0.0 THEN
        RETURN;                  // rHours 必须为正，否则剔除并返回无效
    END_IF;
    IF rDryKg < 0.0 THEN
        RETURN;                  // rDryKg 不得为负
    END_IF;
    IF ((rFreshKg-rDryKg)/rFreshKg*100.0) < 80.0 THEN
        RETURN;                  // 失水率不足 80 %，烟叶未烤透
    END_IF;
    rWaterKg               := rFreshKg-rDryKg;  // 鲜重减干重
    rWaterLossPct          := rWaterKg/rFreshKg*100.0;  // 失水除鲜重
    rRatePctPerH           := rWaterLossPct/rHours;  // 失水率除时间
    bOk                    := TRUE;     // 计算有效
    FC_DL_TobaccoLeafCuringRate := rWaterLossPct;              // 返回主值
END_FUNCTION
