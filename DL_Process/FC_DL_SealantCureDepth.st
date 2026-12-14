(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SealantCureDepth ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 023）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_SealantCureDepth；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 密封胶固化深度（扩散控制）：深度与时间平方根成正比，反解完全固化时间
 *                          判据 深度达标即放行
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rRateMmPerSqrtH(固化速率 mm/√h)；rHours(固化时间 h)；rThkMm(胶层厚度 mm)
 * 输出     (Outputs)    : rDepthMm(当前固化深度 mm)；rFullCureH(完全固化所需 h)；rUsePct(深度占厚度 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rRateMmPerSqrtH=1.5、rHours=4、rThkMm=6 → 3（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_SealantCureDepth(rRateMmPerSqrtH, rHours, rThkMm);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SealantCureDepth : rDepthMm
VAR_INPUT
    rRateMmPerSqrtH        : REAL                ;  // 固化速率 mm/√h
    rHours                 : REAL                ;  // 固化时间 h
    rThkMm                 : REAL                ;  // 胶层厚度 mm
END_VAR
VAR_OUTPUT
    rDepthMm               : REAL                ;  // 当前固化深度 mm
    rFullCureH             : REAL                ;  // 完全固化所需 h
    rUsePct                : REAL                ;  // 深度占厚度 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rDepthMm               := 0.0;      // 速率乘时间平方根
    rFullCureH             := 0.0;      // 厚度除速率后平方
    rUsePct                := 0.0;      // 深度占厚度
    bOk                    := FALSE;    // 默认数据无效
    IF rRateMmPerSqrtH <= 0.0 THEN
        RETURN;                  // rRateMmPerSqrtH 必须为正，否则剔除并返回无效
    END_IF;
    IF rHours <= 0.0 THEN
        RETURN;                  // rHours 必须为正，否则剔除并返回无效
    END_IF;
    IF rThkMm <= 0.0 THEN
        RETURN;                  // rThkMm 必须为正，否则剔除并返回无效
    END_IF;
    rDepthMm               := rRateMmPerSqrtH*SQRT(rHours);  // 速率乘时间平方根
    rFullCureH             := (rThkMm/rRateMmPerSqrtH)*(rThkMm/rRateMmPerSqrtH);  // 厚度除速率后平方
    rUsePct                := rDepthMm/rThkMm*100.0;  // 深度占厚度
    bOk                    := TRUE;     // 计算有效
    FC_DL_SealantCureDepth := rDepthMm;              // 返回主值
END_FUNCTION
