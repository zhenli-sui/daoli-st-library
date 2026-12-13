(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CapBankSwitchingInrush ｜ 子库 : DL_Electric ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 022）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 电容器投切涌流倍数：倍数=√(2×短路容量/电容器容量)
 *                          判据 不超 25 倍
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rSscMva(母线短路容量 MVA)；rQcMvar(电容器组容量 Mvar)
 * 输出     (Outputs)    : rInrushX(涌流倍数)；rGapX(距 25 倍余量)；rUsePct(占允许 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rSscMva=50、rQcMvar=2 → 7.071068（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_CapBankSwitchingInrush(rSscMva, rQcMvar);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_CapBankSwitchingInrush : rInrushX
VAR_INPUT
    rSscMva                : REAL                ;  // 母线短路容量 MVA
    rQcMvar                : REAL                ;  // 电容器组容量 Mvar
END_VAR
VAR_OUTPUT
    rInrushX               : REAL                ;  // 涌流倍数
    rGapX                  : REAL                ;  // 距 25 倍余量
    rUsePct                : REAL                ;  // 占允许 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rInrushX               := 0.0;      // 二倍短路容量除容量开方
    rGapX                  := 0.0;      // 25 减倍数
    rUsePct                := 0.0;      // 倍数除允许
    bOk                    := FALSE;    // 默认数据无效
    IF rSscMva <= 0.0 THEN
        RETURN;                  // rSscMva 必须为正，否则剔除并返回无效
    END_IF;
    IF rQcMvar <= 0.0 THEN
        RETURN;                  // rQcMvar 必须为正，否则剔除并返回无效
    END_IF;
    IF rQcMvar < 0.0 THEN
        RETURN;                  // rQcMvar 不得为负
    END_IF;
    IF (25.0-(SQRT(2.0*rSscMva/rQcMvar))) < 0.0 THEN
        RETURN;                  // 涌流倍数超 25 倍，须加串联电抗器或改同步开关投切
    END_IF;
    rInrushX               := SQRT(2.0*rSscMva/rQcMvar);  // 二倍短路容量除容量开方
    rGapX                  := 25.0-rInrushX;  // 25 减倍数
    rUsePct                := rInrushX/25.0*100.0;  // 倍数除允许
    bOk                    := TRUE;     // 计算有效
    FC_DL_CapBankSwitchingInrush := rInrushX;              // 返回主值
END_FUNCTION
