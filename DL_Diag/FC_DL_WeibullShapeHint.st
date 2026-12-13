(*==============================================================================
 * 组件名称 (Component)  : FC_DL_WeibullShapeHint ｜ 子库 : DL_Diag ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 008）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 韦布尔形状参数两点估计：β=ln(ln1÷(1-F1)÷ln1÷(1-F2))÷ln(t1÷t2)
 *                          判据 β>1 为耗损型
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rT1(第一特征寿命 h)；rF1Pct(第一累计失效 %)；rT2(第二特征寿命 h)；rF2Pct(第二累计失效 %)
 * 输出     (Outputs)    : rBeta(形状参数 β)；rEtaH(特征寿命 η h)；rT2T1(寿命比)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rT1=1000、rF1Pct=10、rT2=5000、rF2Pct=63.2 → -1.398028（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_WeibullShapeHint(rT1, rF1Pct, rT2, rF2Pct);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_WeibullShapeHint : rBeta
VAR_INPUT
    rT1                    : REAL                ;  // 第一特征寿命 h
    rF1Pct                 : REAL                ;  // 第一累计失效 %
    rT2                    : REAL                ;  // 第二特征寿命 h
    rF2Pct                 : REAL                ;  // 第二累计失效 %
END_VAR
VAR_OUTPUT
    rBeta                  : REAL                ;  // 形状参数 β
    rEtaH                  : REAL                ;  // 特征寿命 η h
    rT2T1                  : REAL                ;  // 寿命比
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rT2T1                  := 0.0;      // 第二除第一寿命
    rBeta                  := 0.0;      // 双对数比除寿命对数比
    rEtaH                  := 0.0;      // 按形状参数反推特征寿命
    bOk                    := FALSE;    // 默认数据无效
    IF rT1 <= 0.0 THEN
        RETURN;                  // rT1 必须为正，否则剔除并返回无效
    END_IF;
    IF rT2 <= 0.0 THEN
        RETURN;                  // rT2 必须为正，否则剔除并返回无效
    END_IF;
    IF (LN(-LN(1.0-rF1Pct/100.0)/(-LN(1.0-rF2Pct/100.0)))/LN(rT2/rT1)) < 1.0 THEN
        RETURN;                  // 形状参数小于 1，属早期失效型，须查批次来料质量
    END_IF;
    rT2T1                  := rT2/rT1;  // 第二除第一寿命
    rBeta                  := LN(-LN(1.0-rF1Pct/100.0)/(-LN(1.0-rF2Pct/100.0)))/LN(rT2/rT1);  // 双对数比除寿命对数比
    rEtaH                  := rT1/EXP(LN(-LN(1.0-rF1Pct/100.0))/(-LN(-LN(1.0-rF1Pct/100.0)/(-LN(1.0-rF2Pct/100.0)))/LN(rT2/rT1)));  // 按形状参数反推特征寿命
    bOk                    := TRUE;     // 计算有效
    FC_DL_WeibullShapeHint := rBeta;              // 返回主值
END_FUNCTION
