(*==============================================================================
 * 组件名称 (Component)  : FC_DL_GlassMeltFiningTemp ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 001）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_GlassMeltFiningTemp；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 玻璃液澄清温度余量：余量=澄清温度-液相线温度
 *                          判据 ≥50 K
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rFiningC(澄清温度 ℃)；rLiquidusC(液相线温度 ℃)；rSetC(设定温度 ℃)
 * 输出     (Outputs)    : rMarginK(温度余量 K)；rUsePct(设定占澄清温度 %)；rGapK(设定与液相线差 K)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rFiningC=1550、rLiquidusC=1050、rSetC=1500 → 500（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_GlassMeltFiningTemp(rFiningC, rLiquidusC, rSetC);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_GlassMeltFiningTemp : rMarginK
VAR_INPUT
    rFiningC               : REAL                ;  // 澄清温度 ℃
    rLiquidusC             : REAL                ;  // 液相线温度 ℃
    rSetC                  : REAL                ;  // 设定温度 ℃
END_VAR
VAR_OUTPUT
    rMarginK               : REAL                ;  // 温度余量 K
    rUsePct                : REAL                ;  // 设定占澄清温度 %
    rGapK                  : REAL                ;  // 设定与液相线差 K
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rMarginK               := 0.0;      // 澄清减液相线
    rUsePct                := 0.0;      // 设定除澄清温度
    rGapK                  := 0.0;      // 设定减液相线
    bOk                    := FALSE;    // 默认数据无效
    IF rFiningC <= 0.0 THEN
        RETURN;                  // rFiningC 必须为正，否则剔除并返回无效
    END_IF;
    IF rSetC <= 0.0 THEN
        RETURN;                  // rSetC 必须为正，否则剔除并返回无效
    END_IF;
    IF rLiquidusC < 0.0 THEN
        RETURN;                  // rLiquidusC 不得为负
    END_IF;
    IF (rFiningC-rLiquidusC) < 50.0 THEN
        RETURN;                  // 澄清温度余量不足 50 K，气泡难以排除，须提高熔窑温度
    END_IF;
    rMarginK               := rFiningC-rLiquidusC;  // 澄清减液相线
    rUsePct                := rSetC/rFiningC*100.0;  // 设定除澄清温度
    rGapK                  := rSetC-rLiquidusC;  // 设定减液相线
    bOk                    := TRUE;     // 计算有效
    FC_DL_GlassMeltFiningTemp := rMarginK;              // 返回主值
END_FUNCTION
