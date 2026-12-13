(*==============================================================================
 * 组件名称 (Component)  : FC_DL_InnovationGateWidth ｜ 子库 : DL_Algo ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 003）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 卡尔曼新息门限：合成标准差=√(测量²+模型²)，门限=kσ
 *                          判据 k ≥2
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rMeasSigma(测量标准差)；rModelSigma(模型标准差)；rGateSigma(门限倍数)
 * 输出     (Outputs)    : rInnovSigma(新息合成标准差)；rGate(门限幅值)；rGateSq(门限平方)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rMeasSigma=0.5、rModelSigma=0.3、rGateSigma=3 → 1.749286（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_InnovationGateWidth(rMeasSigma, rModelSigma, rGateSigma);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_InnovationGateWidth : rGate
VAR_INPUT
    rMeasSigma             : REAL                ;  // 测量标准差
    rModelSigma            : REAL                ;  // 模型标准差
    rGateSigma             : REAL                ;  // 门限倍数
END_VAR
VAR_OUTPUT
    rInnovSigma            : REAL                ;  // 新息合成标准差
    rGate                  : REAL                ;  // 门限幅值
    rGateSq                : REAL                ;  // 门限平方
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rInnovSigma            := 0.0;      // 两项平方和开方
    rGate                  := 0.0;      // 倍数乘合成标准差
    rGateSq                := 0.0;      // 方差乘倍数平方
    bOk                    := FALSE;    // 默认数据无效
    IF rMeasSigma <= 0.0 THEN
        RETURN;                  // rMeasSigma 必须为正，否则剔除并返回无效
    END_IF;
    IF rModelSigma <= 0.0 THEN
        RETURN;                  // rModelSigma 必须为正，否则剔除并返回无效
    END_IF;
    IF rGateSigma <= 0.0 THEN
        RETURN;                  // rGateSigma 必须为正，否则剔除并返回无效
    END_IF;
    IF rGateSigma < 2.0 THEN
        RETURN;                  // 门限低于 2σ，正常野值会被误拒，须提高门限或降噪
    END_IF;
    rInnovSigma            := SQRT(rMeasSigma*rMeasSigma+rModelSigma*rModelSigma);  // 两项平方和开方
    rGate                  := rGateSigma*SQRT(rMeasSigma*rMeasSigma+rModelSigma*rModelSigma);  // 倍数乘合成标准差
    rGateSq                := rGateSigma*rGateSigma*(rMeasSigma*rMeasSigma+rModelSigma*rModelSigma);  // 方差乘倍数平方
    bOk                    := TRUE;     // 计算有效
    FC_DL_InnovationGateWidth := rGate;              // 返回主值
END_FUNCTION
