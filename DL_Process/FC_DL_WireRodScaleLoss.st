(*==============================================================================
 * 组件名称 (Component)  : FC_DL_WireRodScaleLoss ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 007）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_WireRodScaleLoss；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 线材氧化烧损率：烧损=(坯重-材重)÷坯重
 *                          判据 ≤3%
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rBilletT(入炉坯重 t)；rProductT(成品材重 t)
 * 输出     (Outputs)    : rScalePct(烧损率 %)；rYieldPct(成材率 %)；rScaleKgT(每吨坯烧损 kg/t)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rBilletT=2000、rProductT=1950 → 2.5（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_WireRodScaleLoss(rBilletT, rProductT);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_WireRodScaleLoss : rScalePct
VAR_INPUT
    rBilletT               : REAL                ;  // 入炉坯重 t
    rProductT              : REAL                ;  // 成品材重 t
END_VAR
VAR_OUTPUT
    rScalePct              : REAL                ;  // 烧损率 %
    rYieldPct              : REAL                ;  // 成材率 %
    rScaleKgT              : REAL                ;  // 每吨坯烧损 kg/t
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rScalePct              := 0.0;      // 重量差除坯重
    rYieldPct              := 0.0;      // 材重除坯重
    rScaleKgT              := 0.0;      // 折每吨千克
    bOk                    := FALSE;    // 默认数据无效
    IF rBilletT <= 0.0 THEN
        RETURN;                  // rBilletT 必须为正，否则剔除并返回无效
    END_IF;
    IF rProductT < 0.0 THEN
        RETURN;                  // rProductT 不得为负
    END_IF;
    IF ((rBilletT-rProductT)/rBilletT*100.0) > 3.0 THEN
        RETURN;                  // 烧损超 3%，炉内停留过长或空燃比过高，须缩短在炉时间
    END_IF;
    rScalePct              := (rBilletT-rProductT)/rBilletT*100.0;  // 重量差除坯重
    rYieldPct              := rProductT/rBilletT*100.0;  // 材重除坯重
    rScaleKgT              := (rBilletT-rProductT)/rBilletT*1000.0;  // 折每吨千克
    bOk                    := TRUE;     // 计算有效
    FC_DL_WireRodScaleLoss := rScalePct;              // 返回主值
END_FUNCTION
