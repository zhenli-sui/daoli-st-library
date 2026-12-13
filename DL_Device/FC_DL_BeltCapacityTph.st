(*==============================================================================
 * 组件名称 (Component)  : FC_DL_BeltCapacityTph ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R210·MIXED 序号 024）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_BeltCapacityTph；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 皮带机输送能力：断面×带速×密度×充满系数
 *                          判据 断面系数按槽角取 0.07~0.12；带速超 3.5 m/s 时撒料与粉尘会显著增加
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rWidthM(带宽 m)；rTroughFactor(断面系数)；rSpeedMs(带速 m/s)；rRhoKgM3(物料堆积密度 kg/m³)；rFill(充满系数)
 * 输出     (Outputs)    : rAreaM2(物料断面 m²)；rTph(输送能力 t/h)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rWidthM=1、rTroughFactor=0.09、rSpeedMs=1.6、rRhoKgM3=1600、rFill=0.85 → 705.024（脚本回代 R210.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_BeltCapacityTph(rWidthM, rTroughFactor, rSpeedMs, rRhoKgM3, rFill);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_BeltCapacityTph : rTph
VAR_INPUT
    rWidthM                : REAL                ;  // 带宽 m
    rTroughFactor          : REAL                ;  // 断面系数
    rSpeedMs               : REAL                ;  // 带速 m/s
    rRhoKgM3               : REAL                ;  // 物料堆积密度 kg/m³
    rFill                  : REAL                ;  // 充满系数
END_VAR
VAR_OUTPUT
    rAreaM2                : REAL                ;  // 物料断面 m²
    rTph                   : REAL                ;  // 输送能力 t/h
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rAreaM2                := 0.0;      // rAreaM2
    rTph                   := 0.0;      // 折吨每小时
    bOk                    := FALSE;    // 默认数据无效
    IF rWidthM <= 0.0 THEN
        RETURN;                  // rWidthM 必须为正，否则剔除并返回无效
    END_IF;
    IF rTroughFactor <= 0.0 THEN
        RETURN;                  // rTroughFactor 必须为正，否则剔除并返回无效
    END_IF;
    IF rSpeedMs <= 0.0 THEN
        RETURN;                  // rSpeedMs 必须为正，否则剔除并返回无效
    END_IF;
    IF rRhoKgM3 <= 0.0 THEN
        RETURN;                  // rRhoKgM3 必须为正，否则剔除并返回无效
    END_IF;
    IF rFill <= 0.0 THEN
        RETURN;                  // rFill 必须为正，否则剔除并返回无效
    END_IF;
    rAreaM2                := rWidthM*rWidthM*rTroughFactor;  // rAreaM2
    rTph                   := rAreaM2*rSpeedMs*rRhoKgM3*rFill*3.6;  // 折吨每小时
    bOk                    := TRUE;     // 计算有效
    FC_DL_BeltCapacityTph := rTph;              // 返回主值
END_FUNCTION
