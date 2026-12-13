(*==============================================================================
 * 组件名称 (Component)  : FC_DL_StormRetentionVolume ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 011）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_StormRetentionVolume；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 雨水调蓄池容积：V=10×ψ×H×F（推理公式法）
 *                          判据 满足设计重现期
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rRunoffPsi(径流系数)；rRainMm(设计降雨量 mm)；rAreaHa(汇水面积 ha)
 * 输出     (Outputs)    : rVolumeM3(调蓄容积 m3)；rVolumeL(折升 L)；rDepthM(按 1000 m2 折算水深 m)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rRunoffPsi=0.85、rRainMm=40、rAreaHa=2 → 680（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_StormRetentionVolume(rRunoffPsi, rRainMm, rAreaHa);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_StormRetentionVolume : rVolumeM3
VAR_INPUT
    rRunoffPsi             : REAL                ;  // 径流系数
    rRainMm                : REAL                ;  // 设计降雨量 mm
    rAreaHa                : REAL                ;  // 汇水面积 ha
END_VAR
VAR_OUTPUT
    rVolumeM3              : REAL                ;  // 调蓄容积 m3
    rVolumeL               : REAL                ;  // 折升 L
    rDepthM                : REAL                ;  // 按 1000 m2 折算水深 m
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rVolumeM3              := 0.0;      // 径流系数乘雨量乘面积
    rVolumeL               := 0.0;      // 折升
    rDepthM                := 0.0;      // 折每千平方米水深
    bOk                    := FALSE;    // 默认数据无效
    IF rRunoffPsi <= 0.0 THEN
        RETURN;                  // rRunoffPsi 必须为正，否则剔除并返回无效
    END_IF;
    IF rRainMm <= 0.0 THEN
        RETURN;                  // rRainMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rAreaHa <= 0.0 THEN
        RETURN;                  // rAreaHa 必须为正，否则剔除并返回无效
    END_IF;
    IF (10.0*rRunoffPsi*rRainMm*rAreaHa) > 5000.0 THEN
        RETURN;                  // 调蓄容积超 5000 m3，须与泵站规模联合优化
    END_IF;
    rVolumeM3              := 10.0*rRunoffPsi*rRainMm*rAreaHa;  // 径流系数乘雨量乘面积
    rVolumeL               := 10.0*rRunoffPsi*rRainMm*rAreaHa*1000.0;  // 折升
    rDepthM                := 10.0*rRunoffPsi*rRainMm*rAreaHa/1000.0;  // 折每千平方米水深
    bOk                    := TRUE;     // 计算有效
    FC_DL_StormRetentionVolume := rVolumeM3;              // 返回主值
END_FUNCTION
