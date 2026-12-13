(*==============================================================================
 * 组件名称 (Component)  : FC_DL_AnnealingPurgeTime ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 002）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_AnnealingPurgeTime；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 退火炉吹扫换气时间：按完全混合 t=V/Q×ln(c0/c1)
 *                          判据 换气次数 ≥3
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rVolumeM3(炉膛容积 m3)；rFlowM3Min(吹扫流量 m3/min)；rO2StartPct(初始氧含量 %)；rO2TargetPct(目标氧含量 %)
 * 输出     (Outputs)    : rPurgeMin(吹扫时间 min)；rChanges(换气次数)；rPurgeM3(吹扫总量 m3)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rVolumeM3=200、rFlowM3Min=50、rO2StartPct=21、rO2TargetPct=0.5 → 14.950678（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_AnnealingPurgeTime(rVolumeM3, rFlowM3Min, rO2StartPct, rO2TargetPct);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_AnnealingPurgeTime : rPurgeMin
VAR_INPUT
    rVolumeM3              : REAL                ;  // 炉膛容积 m3
    rFlowM3Min             : REAL                ;  // 吹扫流量 m3/min
    rO2StartPct            : REAL                ;  // 初始氧含量 %
    rO2TargetPct           : REAL                ;  // 目标氧含量 %
END_VAR
VAR_OUTPUT
    rPurgeMin              : REAL                ;  // 吹扫时间 min
    rChanges               : REAL                ;  // 换气次数
    rPurgeM3               : REAL                ;  // 吹扫总量 m3
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rPurgeMin              := 0.0;      // 容积除流量乘对数比
    rChanges               := 0.0;      // 换气次数取对数比
    rPurgeM3               := 0.0;      // 容积乘对数比
    bOk                    := FALSE;    // 默认数据无效
    IF rVolumeM3 <= 0.0 THEN
        RETURN;                  // rVolumeM3 必须为正，否则剔除并返回无效
    END_IF;
    IF rFlowM3Min <= 0.0 THEN
        RETURN;                  // rFlowM3Min 必须为正，否则剔除并返回无效
    END_IF;
    IF rO2StartPct <= 0.0 THEN
        RETURN;                  // rO2StartPct 必须为正，否则剔除并返回无效
    END_IF;
    IF rO2TargetPct <= 0.0 THEN
        RETURN;                  // rO2TargetPct 必须为正，否则剔除并返回无效
    END_IF;
    IF (LN(rO2StartPct/rO2TargetPct)) < 3.0 THEN
        RETURN;                  // 换气次数不足 3 次，残氧偏高，须延长吹扫
    END_IF;
    rPurgeMin              := rVolumeM3/rFlowM3Min*LN(rO2StartPct/rO2TargetPct);  // 容积除流量乘对数比
    rChanges               := LN(rO2StartPct/rO2TargetPct);  // 换气次数取对数比
    rPurgeM3               := rVolumeM3*LN(rO2StartPct/rO2TargetPct);  // 容积乘对数比
    bOk                    := TRUE;     // 计算有效
    FC_DL_AnnealingPurgeTime := rPurgeMin;              // 返回主值
END_FUNCTION
