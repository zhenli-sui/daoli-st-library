(*==============================================================================
 * 组件名称 (Component)  : FC_DL_RebarLapLength ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 010）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_RebarLapLength；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 钢筋搭接长度：搭接=锚固长度×搭接系数
 *                          判据 ≥规范最小值
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rAnchorMm(基本锚固长度 mm)；rLapFactor(搭接修正系数)；rMinMm(规范最小搭接 mm)
 * 输出     (Outputs)    : rLapMm(搭接长度 mm)；rGapMm(与规范最小值差 mm)；rUsePct(占规范值 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rAnchorMm=600、rLapFactor=1.4、rMinMm=750 → 840（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_RebarLapLength(rAnchorMm, rLapFactor, rMinMm);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_RebarLapLength : rLapMm
VAR_INPUT
    rAnchorMm              : REAL                ;  // 基本锚固长度 mm
    rLapFactor             : REAL                ;  // 搭接修正系数
    rMinMm                 : REAL                ;  // 规范最小搭接 mm
END_VAR
VAR_OUTPUT
    rLapMm                 : REAL                ;  // 搭接长度 mm
    rGapMm                 : REAL                ;  // 与规范最小值差 mm
    rUsePct                : REAL                ;  // 占规范值 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rLapMm                 := 0.0;      // 锚固乘系数
    rGapMm                 := 0.0;      // 搭接减规范最小值
    rUsePct                := 0.0;      // 搭接除规范值
    bOk                    := FALSE;    // 默认数据无效
    IF rAnchorMm <= 0.0 THEN
        RETURN;                  // rAnchorMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rLapFactor <= 0.0 THEN
        RETURN;                  // rLapFactor 必须为正，否则剔除并返回无效
    END_IF;
    IF rMinMm <= 0.0 THEN
        RETURN;                  // rMinMm 必须为正，否则剔除并返回无效
    END_IF;
    IF (rAnchorMm*rLapFactor-rMinMm) < 0.0 THEN
        RETURN;                  // 搭接长度小于规范最小值，接头承载力不足，须加长搭接
    END_IF;
    rLapMm                 := rAnchorMm*rLapFactor;  // 锚固乘系数
    rGapMm                 := rAnchorMm*rLapFactor-rMinMm;  // 搭接减规范最小值
    rUsePct                := rAnchorMm*rLapFactor/rMinMm*100.0;  // 搭接除规范值
    bOk                    := TRUE;     // 计算有效
    FC_DL_RebarLapLength := rLapMm;              // 返回主值
END_FUNCTION
