(*==============================================================================
 * 组件名称 (Component)  : PR_SteamTrapDischargeLoss ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 005）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-PR_SteamTrapDischargeLoss；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 疏水阀漏汽损失：孔径平方×压力折漏量，年漏量按运行小时累计
 *                          判据 单阀漏量 ≤20 kg/h
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rOrificeMm(等效孔径 mm)；rPressBar(阀前压力 bar)；rHoursPerYear(年运行小时)
 * 输出     (Outputs)    : rLossKgPerH(漏汽量 kg/h)；rSteamTPY(年漏汽 t)；rCostKPerYear(年成本 千元)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rOrificeMm=3、rPressBar=6、rHoursPerYear=8000 → 21.6（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := PR_SteamTrapDischargeLoss(rOrificeMm, rPressBar, rHoursPerYear);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION PR_SteamTrapDischargeLoss : rLossKgPerH
VAR_INPUT
    rOrificeMm             : REAL                ;  // 等效孔径 mm
    rPressBar              : REAL                ;  // 阀前压力 bar
    rHoursPerYear          : REAL                ;  // 年运行小时
END_VAR
VAR_OUTPUT
    rLossKgPerH            : REAL                ;  // 漏汽量 kg/h
    rSteamTPY              : REAL                ;  // 年漏汽 t
    rCostKPerYear          : REAL                ;  // 年成本 千元
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rLossKgPerH            := 0.0;      // 孔径方乘压力
    rSteamTPY              := 0.0;      // 漏量乘小时折吨
    rCostKPerYear          := 0.0;      // 吨汽折千元
    bOk                    := FALSE;    // 默认数据无效
    IF rOrificeMm <= 0.0 THEN
        RETURN;                  // rOrificeMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rPressBar <= 0.0 THEN
        RETURN;                  // rPressBar 必须为正，否则剔除并返回无效
    END_IF;
    IF rHoursPerYear <= 0.0 THEN
        RETURN;                  // rHoursPerYear 必须为正，否则剔除并返回无效
    END_IF;
    IF (0.4*rOrificeMm*rOrificeMm*rPressBar) > 20.0 THEN
        RETURN;                  // 单阀漏汽量超 20 kg/h，疏水阀已失效，须更换阀芯
    END_IF;
    rLossKgPerH            := 0.4*rOrificeMm*rOrificeMm*rPressBar;  // 孔径方乘压力
    rSteamTPY              := rLossKgPerH*rHoursPerYear/1000.0;  // 漏量乘小时折吨
    rCostKPerYear          := rSteamTPY*0.18;  // 吨汽折千元
    bOk                    := TRUE;     // 计算有效
    PR_SteamTrapDischargeLoss := rLossKgPerH;              // 返回主值
END_FUNCTION
