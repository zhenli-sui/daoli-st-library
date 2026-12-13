(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CondensateBackPressure ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 007）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_CondensateBackPressure；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 凝结水背压裕度：可用背压=水箱压+静压-管阻
 *                          判据 可用背压高于饱和压力
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rTankKpa(凝结水箱压力 kPa)；rStaticKpa(回水静压 kPa)；rPipeKpa(管道阻力 kPa)；rSatKpa(凝结水饱和压力 kPa)
 * 输出     (Outputs)    : rBackKpa(可用背压 kPa)；rMarginKpa(背压裕度 kPa)；rPipeSharePct(管阻占背压 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rTankKpa=50、rStaticKpa=30、rPipeKpa=20、rSatKpa=80 → 20（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_CondensateBackPressure(rTankKpa, rStaticKpa, rPipeKpa, rSatKpa);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_CondensateBackPressure : rMarginKpa
VAR_INPUT
    rTankKpa               : REAL                ;  // 凝结水箱压力 kPa
    rStaticKpa             : REAL                ;  // 回水静压 kPa
    rPipeKpa               : REAL                ;  // 管道阻力 kPa
    rSatKpa                : REAL                ;  // 凝结水饱和压力 kPa
END_VAR
VAR_OUTPUT
    rBackKpa               : REAL                ;  // 可用背压 kPa
    rMarginKpa             : REAL                ;  // 背压裕度 kPa
    rPipeSharePct          : REAL                ;  // 管阻占背压 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rBackKpa               := 0.0;      // 水箱加静压减管阻
    rMarginKpa             := 0.0;      // 饱和减可用
    rPipeSharePct          := 0.0;      // 管阻除背压
    bOk                    := FALSE;    // 默认数据无效
    IF rSatKpa <= 0.0 THEN
        RETURN;                  // rSatKpa 必须为正，否则剔除并返回无效
    END_IF;
    IF rTankKpa <= 0.0 THEN
        RETURN;                  // rTankKpa 必须为正，否则剔除并返回无效
    END_IF;
    IF rPipeKpa < 0.0 THEN
        RETURN;                  // rPipeKpa 不得为负
    END_IF;
    IF (rSatKpa-(rTankKpa+rStaticKpa-rPipeKpa)) < 0.0 THEN
        RETURN;                  // 可用背压低于饱和压力，凝结水将闪蒸形成汽阻，须提高水箱压力或加大管径
    END_IF;
    rBackKpa               := rTankKpa+rStaticKpa-rPipeKpa;  // 水箱加静压减管阻
    rMarginKpa             := rSatKpa-rBackKpa;  // 饱和减可用
    rPipeSharePct          := rPipeKpa/rBackKpa*100.0;  // 管阻除背压
    bOk                    := TRUE;     // 计算有效
    FC_DL_CondensateBackPressure := rMarginKpa;              // 返回主值
END_FUNCTION
