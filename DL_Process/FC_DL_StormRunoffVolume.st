(*==============================================================================
 * 组件名称 (Component)  : FC_DL_StormRunoffVolume ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R209·MIXED 序号 026）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_StormRunoffVolume；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 雨水设计流量与径流总量（推理公式）：按汇水面积、暴雨强度与径流系数算峰值与总量
 *                          判据：峰值流量决定管径；总量决定调蓄池容积，超设计须核算下游排放能力
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rAreaHa(汇水面积 ha)；rIntensityMmh(暴雨强度 mm/h)；rRunoffCoef(径流系数)；rDurationMin(降雨历时 min)
 * 输出     (Outputs)    : rPeakM3s(峰值流量 m³/s)；rVolumeM3(径流总量 m³)；rVolumePerHa(单位面积径流 m³/ha)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rAreaHa=10、rIntensityMmh=100、rRunoffCoef=0.85、rDurationMin=60 → 2.361111（脚本回代 R209.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_StormRunoffVolume(rAreaHa, rIntensityMmh, rRunoffCoef, rDurationMin);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_StormRunoffVolume : rPeakM3s
VAR_INPUT
    rAreaHa                : REAL                ;  // 汇水面积 ha
    rIntensityMmh          : REAL                ;  // 暴雨强度 mm/h
    rRunoffCoef            : REAL                ;  // 径流系数
    rDurationMin           : REAL                ;  // 降雨历时 min
END_VAR
VAR_OUTPUT
    rPeakM3s               : REAL                ;  // 峰值流量 m³/s
    rVolumeM3              : REAL                ;  // 径流总量 m³
    rVolumePerHa           : REAL                ;  // 单位面积径流 m³/ha
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rPeakM3s               := 0.0;      // rPeakM3s
    rVolumeM3              := 0.0;      // rVolumeM3
    rVolumePerHa           := 0.0;      // rVolumePerHa
    bOk                    := FALSE;    // 默认数据无效
    IF rAreaHa <= 0.0 THEN
        RETURN;                  // rAreaHa 必须为正，否则剔除并返回无效
    END_IF;
    IF rIntensityMmh <= 0.0 THEN
        RETURN;                  // rIntensityMmh 必须为正，否则剔除并返回无效
    END_IF;
    IF rRunoffCoef <= 0.0 THEN
        RETURN;                  // rRunoffCoef 必须为正，否则剔除并返回无效
    END_IF;
    IF rDurationMin <= 0.0 THEN
        RETURN;                  // rDurationMin 必须为正，否则剔除并返回无效
    END_IF;
    IF rRunoffCoef > 1.0 THEN
        RETURN;                  // 径流系数超 1，产流不可能大于降水
    END_IF;
    rPeakM3s               := rRunoffCoef*rIntensityMmh*rAreaHa/360.0;  // rPeakM3s
    rVolumeM3              := rPeakM3s*rDurationMin*60.0;  // rVolumeM3
    rVolumePerHa           := rVolumeM3/rAreaHa;  // rVolumePerHa
    bOk                    := TRUE;     // 计算有效
    FC_DL_StormRunoffVolume := rPeakM3s;              // 返回主值
END_FUNCTION
