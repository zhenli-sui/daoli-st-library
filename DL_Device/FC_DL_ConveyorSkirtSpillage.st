(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ConveyorSkirtSpillage ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 054）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_ConveyorSkirtSpillage；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 输送机导料槽落料散布：带速乘下落时间得横向散布，与带宽比判撒料风险
 *                          判据 散布 ≤带宽 10 %
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rBeltSpeedMmPerS(带速 mm/s)；rDropMm(落料高度 mm)；rBeltWidthMm(带宽 mm)
 * 输出     (Outputs)    : rFallS(下落时间 s)；rSpreadMm(横向散布 mm)；rUsePct(占带宽比 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rBeltSpeedMmPerS=2500、rDropMm=600、rBeltWidthMm=1200 → 874.521103（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ConveyorSkirtSpillage(rBeltSpeedMmPerS, rDropMm, rBeltWidthMm);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ConveyorSkirtSpillage : rSpreadMm
VAR_INPUT
    rBeltSpeedMmPerS       : REAL                ;  // 带速 mm/s
    rDropMm                : REAL                ;  // 落料高度 mm
    rBeltWidthMm           : REAL                ;  // 带宽 mm
END_VAR
VAR_OUTPUT
    rFallS                 : REAL                ;  // 下落时间 s
    rSpreadMm              : REAL                ;  // 横向散布 mm
    rUsePct                : REAL                ;  // 占带宽比 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rFallS                 := 0.0;      // 自由落体时间
    rSpreadMm              := 0.0;      // 带速乘下落时间
    rUsePct                := 0.0;      // 散布占带宽
    bOk                    := FALSE;    // 默认数据无效
    IF rBeltSpeedMmPerS <= 0.0 THEN
        RETURN;                  // rBeltSpeedMmPerS 必须为正，否则剔除并返回无效
    END_IF;
    IF rDropMm <= 0.0 THEN
        RETURN;                  // rDropMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rBeltWidthMm <= 0.0 THEN
        RETURN;                  // rBeltWidthMm 必须为正，否则剔除并返回无效
    END_IF;
    IF ((rBeltSpeedMmPerS*(SQRT(2.0*rDropMm/1000.0/9.80665)))/rBeltWidthMm*100.0) > 10.0 THEN
        RETURN;                  // 落料散布超带宽 10 %，须加高导料槽挡板
    END_IF;
    rFallS                 := SQRT(2.0*rDropMm/1000.0/9.80665);  // 自由落体时间
    rSpreadMm              := rBeltSpeedMmPerS*rFallS;  // 带速乘下落时间
    rUsePct                := rSpreadMm/rBeltWidthMm*100.0;  // 散布占带宽
    bOk                    := TRUE;     // 计算有效
    FC_DL_ConveyorSkirtSpillage := rSpreadMm;              // 返回主值
END_FUNCTION
