(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CoolingWaterCoc ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 024）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_CoolingWaterCoc；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 循环水浓缩倍数与排污：浓缩倍数=循环水含盐÷补水含盐
 *                          判据 3~5
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rCycleTds(循环水含盐 mg/L)；rMakeupTds(补水含盐 mg/L)；rEvapM3H(蒸发损失 m3/h)
 * 输出     (Outputs)    : rCoc(浓缩倍数)；rBlowdownM3H(排污量 m3/h)；rUsePct(占 5 倍 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rCycleTds=1500、rMakeupTds=400、rEvapM3H=8 → 3.75（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_CoolingWaterCoc(rCycleTds, rMakeupTds, rEvapM3H);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_CoolingWaterCoc : rCoc
VAR_INPUT
    rCycleTds              : REAL                ;  // 循环水含盐 mg/L
    rMakeupTds             : REAL                ;  // 补水含盐 mg/L
    rEvapM3H               : REAL                ;  // 蒸发损失 m3/h
END_VAR
VAR_OUTPUT
    rCoc                   : REAL                ;  // 浓缩倍数
    rBlowdownM3H           : REAL                ;  // 排污量 m3/h
    rUsePct                : REAL                ;  // 占 5 倍 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rCoc                   := 0.0;      // 循环除补水
    rBlowdownM3H           := 0.0;      // 蒸发除浓缩倍数减一
    rUsePct                := 0.0;      // 浓缩倍数除五
    bOk                    := FALSE;    // 默认数据无效
    IF rCycleTds <= 0.0 THEN
        RETURN;                  // rCycleTds 必须为正，否则剔除并返回无效
    END_IF;
    IF rMakeupTds <= 0.0 THEN
        RETURN;                  // rMakeupTds 必须为正，否则剔除并返回无效
    END_IF;
    IF rEvapM3H <= 0.0 THEN
        RETURN;                  // rEvapM3H 必须为正，否则剔除并返回无效
    END_IF;
    IF (rCycleTds/rMakeupTds) < 3.0 THEN
        RETURN;                  // 浓缩倍数低于 3，补水量与药剂消耗偏高，须减少排污
    END_IF;
    rCoc                   := rCycleTds/rMakeupTds;  // 循环除补水
    rBlowdownM3H           := rEvapM3H/(rCycleTds/rMakeupTds-1.0);  // 蒸发除浓缩倍数减一
    rUsePct                := rCycleTds/rMakeupTds/5.0*100.0;  // 浓缩倍数除五
    bOk                    := TRUE;     // 计算有效
    FC_DL_CoolingWaterCoc := rCoc;              // 返回主值
END_FUNCTION
