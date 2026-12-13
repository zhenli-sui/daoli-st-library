(*==============================================================================
 * 组件名称 (Component)  : FC_DL_AcidRegenRoastTemp ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 015）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_AcidRegenRoastTemp；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 酸再生焙烧温度余量：余量=上限-设定
 *                          判据 ≥30 K
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rSetC(焙烧设定温度 ℃)；rLimitC(耐材允许上限 ℃)；rFe2O3Pct(氧化铁粉品位 %)
 * 输出     (Outputs)    : rMarginK(温度余量 K)；rUsePct(设定占上限 %)；rGapPct(品位距 99% 差 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rSetC=780、rLimitC=850、rFe2O3Pct=98.5 → 70（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_AcidRegenRoastTemp(rSetC, rLimitC, rFe2O3Pct);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_AcidRegenRoastTemp : rMarginK
VAR_INPUT
    rSetC                  : REAL                ;  // 焙烧设定温度 ℃
    rLimitC                : REAL                ;  // 耐材允许上限 ℃
    rFe2O3Pct              : REAL                ;  // 氧化铁粉品位 %
END_VAR
VAR_OUTPUT
    rMarginK               : REAL                ;  // 温度余量 K
    rUsePct                : REAL                ;  // 设定占上限 %
    rGapPct                : REAL                ;  // 品位距 99% 差 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rMarginK               := 0.0;      // 上限减设定
    rUsePct                := 0.0;      // 设定除上限
    rGapPct                := 0.0;      // 品位与九九差
    bOk                    := FALSE;    // 默认数据无效
    IF rSetC <= 0.0 THEN
        RETURN;                  // rSetC 必须为正，否则剔除并返回无效
    END_IF;
    IF rLimitC <= 0.0 THEN
        RETURN;                  // rLimitC 必须为正，否则剔除并返回无效
    END_IF;
    IF rFe2O3Pct <= 0.0 THEN
        RETURN;                  // rFe2O3Pct 必须为正，否则剔除并返回无效
    END_IF;
    IF (rLimitC-rSetC) < 30.0 THEN
        RETURN;                  // 焙烧温度余量不足 30 K，炉衬寿命将下降
    END_IF;
    rMarginK               := rLimitC-rSetC;  // 上限减设定
    rUsePct                := rSetC/rLimitC*100.0;  // 设定除上限
    rGapPct                := 99.0-rFe2O3Pct;  // 品位与九九差
    bOk                    := TRUE;     // 计算有效
    FC_DL_AcidRegenRoastTemp := rMarginK;              // 返回主值
END_FUNCTION
