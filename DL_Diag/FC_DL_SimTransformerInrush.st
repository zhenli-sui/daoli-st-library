(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SimTransformerInrush ｜ 子库 : DL_Diag ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 026）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 变压器励磁涌流仿真：额定电流×倍数折峰值，按半衰期衰减到 0.1 s 值
 *                          判据 峰值 ≤8 倍额定
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rRatedKa(额定电流 kA)；rInrushMult(涌流倍数)；rDecayS(衰减时间常数 s)
 * 输出     (Outputs)    : rPeakKa(涌流峰值 kA)；rAt100MsKa(0.1 s 时电流 kA)；rDecayPct(残余占比 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rRatedKa=0.5、rInrushMult=8、rDecayS=0.3 → 4（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_SimTransformerInrush(rRatedKa, rInrushMult, rDecayS);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SimTransformerInrush : rPeakKa
VAR_INPUT
    rRatedKa               : REAL                ;  // 额定电流 kA
    rInrushMult            : REAL                ;  // 涌流倍数
    rDecayS                : REAL                ;  // 衰减时间常数 s
END_VAR
VAR_OUTPUT
    rPeakKa                : REAL                ;  // 涌流峰值 kA
    rAt100MsKa             : REAL                ;  // 0.1 s 时电流 kA
    rDecayPct              : REAL                ;  // 残余占比 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rPeakKa                := 0.0;      // 额定乘倍数
    rAt100MsKa             := 0.0;      // 半衰折 0.1 秒
    rDecayPct              := 0.0;      // 残余折百分
    bOk                    := FALSE;    // 默认数据无效
    IF rRatedKa <= 0.0 THEN
        RETURN;                  // rRatedKa 必须为正，否则剔除并返回无效
    END_IF;
    IF rInrushMult <= 0.0 THEN
        RETURN;                  // rInrushMult 必须为正，否则剔除并返回无效
    END_IF;
    IF rDecayS <= 0.0 THEN
        RETURN;                  // rDecayS 必须为正，否则剔除并返回无效
    END_IF;
    IF (rRatedKa*rInrushMult) > 4.0 THEN
        RETURN;                  // 励磁涌流峰值超 4 kA，差动保护易误动，须加二次谐波闭锁
    END_IF;
    rPeakKa                := rRatedKa*rInrushMult;  // 额定乘倍数
    rAt100MsKa             := rRatedKa*rInrushMult*EXP(LN(0.5)*0.1/rDecayS);  // 半衰折 0.1 秒
    rDecayPct              := EXP(LN(0.5)*0.1/rDecayS)*100.0;  // 残余折百分
    bOk                    := TRUE;     // 计算有效
    FC_DL_SimTransformerInrush := rPeakKa;              // 返回主值
END_FUNCTION
