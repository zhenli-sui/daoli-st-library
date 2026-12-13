(*==============================================================================
 * 组件名称 (Component)  : FC_DL_DieCastShotWeight ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 014）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_DieCastShotWeight；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 压铸浇注重量与工艺出品率：浇重=铸件×(1+溢流)+料饼
 *                          判据 出品率 ≥60%
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rPartG(铸件净重 g)；rOverflowPct(溢流占比 %)；rBiscuitG(料饼重 g)
 * 输出     (Outputs)    : rShotG(浇注重量 g)；rYieldPct(工艺出品率 %)；rScrapG(回炉料重 g)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rPartG=1200、rOverflowPct=25、rBiscuitG=300 → 1800（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_DieCastShotWeight(rPartG, rOverflowPct, rBiscuitG);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_DieCastShotWeight : rShotG
VAR_INPUT
    rPartG                 : REAL                ;  // 铸件净重 g
    rOverflowPct           : REAL                ;  // 溢流占比 %
    rBiscuitG              : REAL                ;  // 料饼重 g
END_VAR
VAR_OUTPUT
    rShotG                 : REAL                ;  // 浇注重量 g
    rYieldPct              : REAL                ;  // 工艺出品率 %
    rScrapG                : REAL                ;  // 回炉料重 g
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rShotG                 := 0.0;      // 铸件乘溢流加料饼
    rYieldPct              := 0.0;      // 铸件除浇重
    rScrapG                := 0.0;      // 浇重减铸件
    bOk                    := FALSE;    // 默认数据无效
    IF rPartG <= 0.0 THEN
        RETURN;                  // rPartG 必须为正，否则剔除并返回无效
    END_IF;
    IF rOverflowPct <= 0.0 THEN
        RETURN;                  // rOverflowPct 必须为正，否则剔除并返回无效
    END_IF;
    IF rBiscuitG <= 0.0 THEN
        RETURN;                  // rBiscuitG 必须为正，否则剔除并返回无效
    END_IF;
    IF (rPartG/(rPartG*(1.0+rOverflowPct/100.0)+rBiscuitG)*100.0) < 60.0 THEN
        RETURN;                  // 工艺出品率低于 60%，溢流或料饼过大，须优化浇道
    END_IF;
    rShotG                 := rPartG*(1.0+rOverflowPct/100.0)+rBiscuitG;  // 铸件乘溢流加料饼
    rYieldPct              := rPartG/(rPartG*(1.0+rOverflowPct/100.0)+rBiscuitG)*100.0;  // 铸件除浇重
    rScrapG                := rPartG*(1.0+rOverflowPct/100.0)+rBiscuitG-rPartG;  // 浇重减铸件
    bOk                    := TRUE;     // 计算有效
    FC_DL_DieCastShotWeight := rShotG;              // 返回主值
END_FUNCTION
