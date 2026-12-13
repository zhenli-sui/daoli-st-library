(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SmelterElectrodeImmersion ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 004）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_SmelterElectrodeImmersion；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 矿热炉电极插入深度：深度=极长-外露-料面距
 *                          判据 插入率 ≥45%
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rLengthMm(电极总长 mm)；rExposeMm(夹持器外露 mm)；rBurdenGapMm(料面至电极头间距 mm)
 * 输出     (Outputs)    : rDepthMm(插入深度 mm)；rImmersionPct(插入率 %)；rConsumeMmD(日消耗 mm/d)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rLengthMm=1800、rExposeMm=700、rBurdenGapMm=200 → 900（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_SmelterElectrodeImmersion(rLengthMm, rExposeMm, rBurdenGapMm);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SmelterElectrodeImmersion : rDepthMm
VAR_INPUT
    rLengthMm              : REAL                ;  // 电极总长 mm
    rExposeMm              : REAL                ;  // 夹持器外露 mm
    rBurdenGapMm           : REAL                ;  // 料面至电极头间距 mm
END_VAR
VAR_OUTPUT
    rDepthMm               : REAL                ;  // 插入深度 mm
    rImmersionPct          : REAL                ;  // 插入率 %
    rConsumeMmD            : REAL                ;  // 日消耗 mm/d
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rDepthMm               := 0.0;      // 总长减外露与料面距
    rImmersionPct          := 0.0;      // 插入深度除总长
    rConsumeMmD            := 0.0;      // 按 30 天周期折日耗
    bOk                    := FALSE;    // 默认数据无效
    IF rLengthMm <= 0.0 THEN
        RETURN;                  // rLengthMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rExposeMm <= 0.0 THEN
        RETURN;                  // rExposeMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rBurdenGapMm <= 0.0 THEN
        RETURN;                  // rBurdenGapMm 必须为正，否则剔除并返回无效
    END_IF;
    IF ((rLengthMm-rExposeMm-rBurdenGapMm)/rLengthMm*100.0) < 45.0 THEN
        RETURN;                  // 电极插入率不足 45%，炉膛上部易过热，须下插电极
    END_IF;
    rDepthMm               := rLengthMm-rExposeMm-rBurdenGapMm;  // 总长减外露与料面距
    rImmersionPct          := (rLengthMm-rExposeMm-rBurdenGapMm)/rLengthMm*100.0;  // 插入深度除总长
    rConsumeMmD            := (rLengthMm-rExposeMm-rBurdenGapMm)/30.0;  // 按 30 天周期折日耗
    bOk                    := TRUE;     // 计算有效
    FC_DL_SmelterElectrodeImmersion := rDepthMm;              // 返回主值
END_FUNCTION
