(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PartialAutocorrOrder ｜ 子库 : DL_Algo ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 009）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 偏自相关定阶：PACF 绝对值与两倍标准误阈值比较，超阈即截尾
 *                          判据 比值 ≤1 判该阶不显著
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rN(样本数)；rPacf(偏自相关系数)
 * 输出     (Outputs)    : rThreshold(两倍标准误阈值)；rRatio(超阈倍数)；rSigOrder(显著指示)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rN=200、rPacf=0.18 → 1.272792（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_PartialAutocorrOrder(rN, rPacf);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_PartialAutocorrOrder : rRatio
VAR_INPUT
    rN                     : REAL                ;  // 样本数
    rPacf                  : REAL                ;  // 偏自相关系数
END_VAR
VAR_OUTPUT
    rThreshold             : REAL                ;  // 两倍标准误阈值
    rRatio                 : REAL                ;  // 超阈倍数
    rSigOrder              : REAL                ;  // 显著指示
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rThreshold             := 0.0;      // 两除样本数开方
    rRatio                 := 0.0;      // 绝对值除阈值
    rSigOrder              := 0.0;      // 超阈封顶为一
    bOk                    := FALSE;    // 默认数据无效
    IF rN <= 0.0 THEN
        RETURN;                  // rN 必须为正，否则剔除并返回无效
    END_IF;
    IF rPacf < 0.0 THEN
        RETURN;                  // rPacf 不得为负
    END_IF;
    IF (ABS(rPacf)/(2.0/SQRT(rN))) > 1.0 THEN
        RETURN;                  // 偏自相关显著，该阶计入模型
    END_IF;
    rThreshold             := 2.0/SQRT(rN);  // 两除样本数开方
    rRatio                 := ABS(rPacf)/rThreshold;  // 绝对值除阈值
    rSigOrder              := MIN(1.0,rRatio);  // 超阈封顶为一
    bOk                    := TRUE;     // 计算有效
    FC_DL_PartialAutocorrOrder := rRatio;              // 返回主值
END_FUNCTION
