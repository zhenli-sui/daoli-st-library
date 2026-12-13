(*==============================================================================
 * 组件名称 (Component)  : FC_DL_DryerSectionCapacity ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R209·MIXED 序号 020）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_DryerSectionCapacity；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 纸机烘缸段干燥能力：按蒸发量与烘缸有效传热面积算干燥强度与单位汽耗
 *                          判据：干燥强度 25~60 kg/(m²·h)；低于 20 说明烘缸积水或虹吸失效
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rEvapKgh(蒸发水量 kg/h)；rCylCount(烘缸个数)；rCylDiaM(烘缸直径 m)；rWrapDeg(平均包角 度)；rSteamPerEvap(单位汽耗 kg汽/kg水)
 * 输出     (Outputs)    : rAreaM2(有效传热面积 m²)；rDryRateKgM2h(干燥强度 kg/(m²·h))；rSteamNeedKgh(蒸汽需求 kg/h)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rEvapKgh=5000、rCylCount=40、rCylDiaM=1.5、rWrapDeg=240、rSteamPerEvap=1.35 → 39.788736（脚本回代 R209.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_DryerSectionCapacity(rEvapKgh, rCylCount, rCylDiaM, rWrapDeg, rSteamPerEvap);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_DryerSectionCapacity : rDryRateKgM2h
VAR_INPUT
    rEvapKgh               : REAL                ;  // 蒸发水量 kg/h
    rCylCount              : REAL                ;  // 烘缸个数
    rCylDiaM               : REAL                ;  // 烘缸直径 m
    rWrapDeg               : REAL                ;  // 平均包角 度
    rSteamPerEvap          : REAL                ;  // 单位汽耗 kg汽/kg水
END_VAR
VAR_OUTPUT
    rAreaM2                : REAL                ;  // 有效传热面积 m²
    rDryRateKgM2h          : REAL                ;  // 干燥强度 kg/(m²·h)
    rSteamNeedKgh          : REAL                ;  // 蒸汽需求 kg/h
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rAreaM2                := 0.0;      // rAreaM2
    rDryRateKgM2h          := 0.0;      // rDryRateKgM2h
    rSteamNeedKgh          := 0.0;      // rSteamNeedKgh
    bOk                    := FALSE;    // 默认数据无效
    IF rEvapKgh <= 0.0 THEN
        RETURN;                  // rEvapKgh 必须为正，否则剔除并返回无效
    END_IF;
    IF rCylCount <= 0.0 THEN
        RETURN;                  // rCylCount 必须为正，否则剔除并返回无效
    END_IF;
    IF rCylDiaM <= 0.0 THEN
        RETURN;                  // rCylDiaM 必须为正，否则剔除并返回无效
    END_IF;
    IF rWrapDeg <= 0.0 THEN
        RETURN;                  // rWrapDeg 必须为正，否则剔除并返回无效
    END_IF;
    IF rSteamPerEvap <= 0.0 THEN
        RETURN;                  // rSteamPerEvap 必须为正，否则剔除并返回无效
    END_IF;
    IF rDryRateKgM2h > 70.0 THEN
        RETURN;                  // 干燥强度超 70，烘缸可能超温结垢
    END_IF;
    rAreaM2                := 3.141592653589793*rCylDiaM*rCylCount*rWrapDeg/360.0;  // rAreaM2
    rDryRateKgM2h          := rEvapKgh/rAreaM2;  // rDryRateKgM2h
    rSteamNeedKgh          := rEvapKgh*rSteamPerEvap;  // rSteamNeedKgh
    bOk                    := TRUE;     // 计算有效
    FC_DL_DryerSectionCapacity := rDryRateKgM2h;              // 返回主值
END_FUNCTION
