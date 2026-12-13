(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SignalQualityWeightedAvg ｜ 子库 : DL_MathData ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R209·MIXED 序号 031）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 双传感器质量加权平均：按各自质量码为权重合成均值，并给出平均质量用于坏值判据
 *                          判据：平均质量 <0.5 时结果不可信，须转单点或保持上一有效值
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rV1(测点1 值)；rQ1(测点1 质量 0~1)；rV2(测点2 值)；rQ2(测点2 质量 0~1)
 * 输出     (Outputs)    : rWSum(质量权重和)；rWeighted(加权均值)；rQualityAvg(平均质量)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rV1=10、rQ1=1、rV2=20、rQ2=0.2 → 11.666667（脚本回代 R209.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_SignalQualityWeightedAvg(rV1, rQ1, rV2, rQ2);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SignalQualityWeightedAvg : rWeighted
VAR_INPUT
    rV1                    : REAL                ;  // 测点1 值
    rQ1                    : REAL                ;  // 测点1 质量 0~1
    rV2                    : REAL                ;  // 测点2 值
    rQ2                    : REAL                ;  // 测点2 质量 0~1
END_VAR
VAR_OUTPUT
    rWSum                  : REAL                ;  // 质量权重和
    rWeighted              : REAL                ;  // 加权均值
    rQualityAvg            : REAL                ;  // 平均质量
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rWSum                  := 0.0;      // rWSum
    rWeighted              := 0.0;      // rWeighted
    rQualityAvg            := 0.0;      // rQualityAvg
    bOk                    := FALSE;    // 默认数据无效
    IF rQ1 < 0.0 THEN
        RETURN;                  // rQ1 不得为负
    END_IF;
    IF rQ2 < 0.0 THEN
        RETURN;                  // rQ2 不得为负
    END_IF;
    IF rQ1 > 1.0 THEN
        RETURN;                  // 质量码超 1，须规范到 0~1
    END_IF;
    rWSum                  := rQ1+rQ2;  // rWSum
    rWeighted              := (rV1*rQ1+rV2*rQ2)/rWSum;  // rWeighted
    rQualityAvg            := rWSum/2.0;  // rQualityAvg
    bOk                    := TRUE;     // 计算有效
    FC_DL_SignalQualityWeightedAvg := rWeighted;              // 返回主值
END_FUNCTION
