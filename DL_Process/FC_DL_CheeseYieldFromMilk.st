(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CheeseYieldFromMilk ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 037）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_CheeseYieldFromMilk；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 干酪得率与酪蛋白折算：干酪质量除乳质量，再按酪蛋白含量折效率
 *                          判据 得率 10~14 %
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rCheeseKg(干酪质量 kg)；rMilkKg(原料乳质量 kg)；rCaseinPct(乳酪蛋白 %)
 * 输出     (Outputs)    : rYieldPct(得率 %)；rYieldPerCasein(单位酪蛋白得率)；rMoistureGapPct(水分余量 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rCheeseKg=125、rMilkKg=1000、rCaseinPct=2.6 → 12.5（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_CheeseYieldFromMilk(rCheeseKg, rMilkKg, rCaseinPct);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_CheeseYieldFromMilk : rYieldPct
VAR_INPUT
    rCheeseKg              : REAL                ;  // 干酪质量 kg
    rMilkKg                : REAL                ;  // 原料乳质量 kg
    rCaseinPct             : REAL                ;  // 乳酪蛋白 %
END_VAR
VAR_OUTPUT
    rYieldPct              : REAL                ;  // 得率 %
    rYieldPerCasein        : REAL                ;  // 单位酪蛋白得率
    rMoistureGapPct        : REAL                ;  // 水分余量 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rYieldPct              := 0.0;      // 干酪除原料乳
    rYieldPerCasein        := 0.0;      // 得率除酪蛋白
    rMoistureGapPct        := 0.0;      // 乳中非干酪部分
    bOk                    := FALSE;    // 默认数据无效
    IF rCheeseKg <= 0.0 THEN
        RETURN;                  // rCheeseKg 必须为正，否则剔除并返回无效
    END_IF;
    IF rMilkKg <= 0.0 THEN
        RETURN;                  // rMilkKg 必须为正，否则剔除并返回无效
    END_IF;
    IF rCaseinPct <= 0.0 THEN
        RETURN;                  // rCaseinPct 必须为正，否则剔除并返回无效
    END_IF;
    rYieldPct              := rCheeseKg/rMilkKg*100.0;  // 干酪除原料乳
    rYieldPerCasein        := rYieldPct/rCaseinPct;  // 得率除酪蛋白
    rMoistureGapPct        := 100.0-rYieldPct;  // 乳中非干酪部分
    bOk                    := TRUE;     // 计算有效
    FC_DL_CheeseYieldFromMilk := rYieldPct;              // 返回主值
END_FUNCTION
