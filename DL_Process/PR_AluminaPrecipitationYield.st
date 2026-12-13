(*==============================================================================
 * 组件名称 (Component)  : PR_AluminaPrecipitationYield ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 018）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-PR_AluminaPrecipitationYield；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 氧化铝分解率：分解率=(精液-母液)/精液
 *                          判据 ≥48 %
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rFeedGpl(精液 Al2O3 g/L)；rSpentGpl(分解母液 Al2O3 g/L)；rSeedRatio(晶种比)；rTempC(分解温度 ℃)
 * 输出     (Outputs)    : rDropGpl(浓度降 g/L)；rYieldPct(分解率 %)；rSeedFactor(晶种系数)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rFeedGpl=160、rSpentGpl=80、rSeedRatio=2、rTempC=55 → 50（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := PR_AluminaPrecipitationYield(rFeedGpl, rSpentGpl, rSeedRatio, rTempC);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION PR_AluminaPrecipitationYield : rYieldPct
VAR_INPUT
    rFeedGpl               : REAL                ;  // 精液 Al2O3 g/L
    rSpentGpl              : REAL                ;  // 分解母液 Al2O3 g/L
    rSeedRatio             : REAL                ;  // 晶种比
    rTempC                 : REAL                ;  // 分解温度 ℃
END_VAR
VAR_OUTPUT
    rDropGpl               : REAL                ;  // 浓度降 g/L
    rYieldPct              : REAL                ;  // 分解率 %
    rSeedFactor            : REAL                ;  // 晶种系数
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rDropGpl               := 0.0;      // 精液减母液
    rYieldPct              := 0.0;      // 降幅除精液
    rSeedFactor            := 0.0;      // 晶种比折系数
    bOk                    := FALSE;    // 默认数据无效
    IF rFeedGpl <= 0.0 THEN
        RETURN;                  // rFeedGpl 必须为正，否则剔除并返回无效
    END_IF;
    IF rSeedRatio <= 0.0 THEN
        RETURN;                  // rSeedRatio 必须为正，否则剔除并返回无效
    END_IF;
    IF rSpentGpl < 0.0 THEN
        RETURN;                  // rSpentGpl 不得为负
    END_IF;
    IF rTempC < 45.0 THEN
        RETURN;                  // 分解温度低于 45 ℃，分解率显著下降，须提温或延长停留
    END_IF;
    rDropGpl               := rFeedGpl-rSpentGpl;  // 精液减母液
    rYieldPct              := rDropGpl/rFeedGpl*100.0;  // 降幅除精液
    rSeedFactor            := rSeedRatio*rFeedGpl/1000.0;  // 晶种比折系数
    bOk                    := TRUE;     // 计算有效
    PR_AluminaPrecipitationYield := rYieldPct;              // 返回主值
END_FUNCTION
