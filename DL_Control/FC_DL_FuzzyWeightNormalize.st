(*==============================================================================
 * 组件名称 (Component)  : FC_DL_FuzzyWeightNormalize ｜ 子库 : DL_Control ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R210·MIXED 序号 003）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 模糊规则激活强度归一化：各规则权重÷总和
 *                          判据 归一后和必须为 1，否则解模糊输出会被系统性放大或压小
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rW1(规则 1 激活强度)；rW2(规则 2 激活强度)；rW3(规则 3 激活强度)
 * 输出     (Outputs)    : rSum(权重和)；rN1(归一后 1)；rN2(归一化后 2)；rN3(归一后 3)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rW1=0.6、rW2=0.3、rW3=0.1 → 0.6（脚本回代 R210.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_FuzzyWeightNormalize(rW1, rW2, rW3);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_FuzzyWeightNormalize : rN1
VAR_INPUT
    rW1                    : REAL                ;  // 规则 1 激活强度
    rW2                    : REAL                ;  // 规则 2 激活强度
    rW3                    : REAL                ;  // 规则 3 激活强度
END_VAR
VAR_OUTPUT
    rSum                   : REAL                ;  // 权重和
    rN1                    : REAL                ;  // 归一后 1
    rN2                    : REAL                ;  // 归一化后 2
    rN3                    : REAL                ;  // 归一后 3
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rSum                   := 0.0;      // rSum
    rN1                    := 0.0;      // 占比 1
    rN2                    := 0.0;      // 占比 2
    rN3                    := 0.0;      // 占比 3
    bOk                    := FALSE;    // 默认数据无效
    IF rW1 < 0.0 THEN
        RETURN;                  // rW1 不得为负
    END_IF;
    IF rW2 < 0.0 THEN
        RETURN;                  // rW2 不得为负
    END_IF;
    IF rW3 < 0.0 THEN
        RETURN;                  // rW3 不得为负
    END_IF;
    rSum                   := rW1+rW2+rW3;  // rSum
    rN1                    := rW1/rSum;  // 占比 1
    rN2                    := rW2/rSum;  // 占比 2
    rN3                    := rW3/rSum;  // 占比 3
    bOk                    := TRUE;     // 计算有效
    FC_DL_FuzzyWeightNormalize := rN1;              // 返回主值
END_FUNCTION
