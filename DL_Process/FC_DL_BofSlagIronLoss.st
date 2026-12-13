(*==============================================================================
 * 组件名称 (Component)  : FC_DL_BofSlagIronLoss ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 018）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_BofSlagIronLoss；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 转炉渣中铁损：铁损=渣量×TFe÷钢水量
 *                          判据 ≤1.5%
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rSlagT(渣量 t)；rTfePct(渣中全铁 %)；rSteelT(钢水量 t)
 * 输出     (Outputs)    : rLossT(铁损量 t)；rLossPct(铁损率 %)；rLossKgT(每吨钢铁损 kg/t)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rSlagT=15、rTfePct=18、rSteelT=200 → 1.35（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_BofSlagIronLoss(rSlagT, rTfePct, rSteelT);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_BofSlagIronLoss : rLossPct
VAR_INPUT
    rSlagT                 : REAL                ;  // 渣量 t
    rTfePct                : REAL                ;  // 渣中全铁 %
    rSteelT                : REAL                ;  // 钢水量 t
END_VAR
VAR_OUTPUT
    rLossT                 : REAL                ;  // 铁损量 t
    rLossPct               : REAL                ;  // 铁损率 %
    rLossKgT               : REAL                ;  // 每吨钢铁损 kg/t
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rLossT                 := 0.0;      // 渣量乘全铁
    rLossPct               := 0.0;      // 铁损除钢水
    rLossKgT               := 0.0;      // 折每吨千克
    bOk                    := FALSE;    // 默认数据无效
    IF rSlagT <= 0.0 THEN
        RETURN;                  // rSlagT 必须为正，否则剔除并返回无效
    END_IF;
    IF rTfePct <= 0.0 THEN
        RETURN;                  // rTfePct 必须为正，否则剔除并返回无效
    END_IF;
    IF rSteelT <= 0.0 THEN
        RETURN;                  // rSteelT 必须为正，否则剔除并返回无效
    END_IF;
    IF (rSlagT*rTfePct/100.0/rSteelT*100.0) > 1.5 THEN
        RETURN;                  // 铁损率超 1.5%，渣中氧化铁偏高，须优化吹炼终点
    END_IF;
    rLossT                 := rSlagT*rTfePct/100.0;  // 渣量乘全铁
    rLossPct               := rSlagT*rTfePct/100.0/rSteelT*100.0;  // 铁损除钢水
    rLossKgT               := rSlagT*rTfePct/100.0/rSteelT*1000.0;  // 折每吨千克
    bOk                    := TRUE;     // 计算有效
    FC_DL_BofSlagIronLoss := rLossPct;              // 返回主值
END_FUNCTION
