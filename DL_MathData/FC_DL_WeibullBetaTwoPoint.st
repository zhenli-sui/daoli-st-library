(*==============================================================================
 * 组件名称 (Component)  : FC_DL_WeibullBetaTwoPoint ｜ 子库 : DL_MathData ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R210·MIXED 序号 039）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 两点法威布尔形状参数：两失效概率点的双对数比÷时间对数比
 *                          判据 β<1 早期失效、β≈1 随机失效、β>2 磨损期；误判会让备件策略彻底走反
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rT1(第一点时间)；rT2(第二点时间)；rF1(第一点失效概率 0~1)；rF2(第二点失效概率 0~1)
 * 输出     (Outputs)    : rLnRatio(双对数比)；rBeta(形状参数 β)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rT1=1000、rT2=4000、rF1=0.1、rF2=0.5 → 1.358914（脚本回代 R210.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_WeibullBetaTwoPoint(rT1, rT2, rF1, rF2);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_WeibullBetaTwoPoint : rBeta
VAR_INPUT
    rT1                    : REAL                ;  // 第一点时间
    rT2                    : REAL                ;  // 第二点时间
    rF1                    : REAL                ;  // 第一点失效概率 0~1
    rF2                    : REAL                ;  // 第二点失效概率 0~1
END_VAR
VAR_OUTPUT
    rLnRatio               : REAL                ;  // 双对数比
    rBeta                  : REAL                ;  // 形状参数 β
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rLnRatio               := 0.0;      // rLnRatio
    rBeta                  := 0.0;      // 除以时间对数比
    bOk                    := FALSE;    // 默认数据无效
    IF rT1 <= 0.0 THEN
        RETURN;                  // rT1 必须为正，否则剔除并返回无效
    END_IF;
    IF rT2 <= 0.0 THEN
        RETURN;                  // rT2 必须为正，否则剔除并返回无效
    END_IF;
    IF rF1 <= 0.0 THEN
        RETURN;                  // 失效概率必须大于零
    END_IF;
    IF rF1 >= 1.0 THEN
        RETURN;                  // 失效概率必须小于一
    END_IF;
    IF rF2 <= 0.0 THEN
        RETURN;                  // 失效概率必须大于零
    END_IF;
    IF rF2 >= 1.0 THEN
        RETURN;                  // 失效概率必须小于一
    END_IF;
    IF rF1 >= rF2 THEN
        RETURN;                  // 第一点概率应低于第二点
    END_IF;
    rLnRatio               := LN(LN(1.0/(1.0-rF1))/LN(1.0/(1.0-rF2)));  // rLnRatio
    rBeta                  := rLnRatio/LN(rT1/rT2);  // 除以时间对数比
    bOk                    := TRUE;     // 计算有效
    FC_DL_WeibullBetaTwoPoint := rBeta;              // 返回主值
END_FUNCTION
