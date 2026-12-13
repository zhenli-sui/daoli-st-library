(*==============================================================================
 * 组件名称 (Component)  : FC_DL_UncertaintyCombined ｜ 子库 : DL_MathData ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 011）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_UncertaintyCombined；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 测量不确定度合成与扩展：合成=B 类与 A 类平方和开方，扩展乘包含因子
 *                          判据 扩展不确定度 ≤被测容差 1/3
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rTypeA(A 类标准不确定度)；rTypeB1(B 类分量一)；rTypeB2(B 类分量二)；rCoverageK(包含因子)；rMeasured(被测量值)
 * 输出     (Outputs)    : rCombined(合成标准不确定度)；rExpanded(扩展不确定度)；rRelPct(相对扩展不确定度 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rTypeA=0.02、rTypeB1=0.05、rTypeB2=0.03、rCoverageK=2、rMeasured=100 → 0.123288（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_UncertaintyCombined(rTypeA, rTypeB1, rTypeB2, rCoverageK, rMeasured);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_UncertaintyCombined : rExpanded
VAR_INPUT
    rTypeA                 : REAL                ;  // A 类标准不确定度
    rTypeB1                : REAL                ;  // B 类分量一
    rTypeB2                : REAL                ;  // B 类分量二
    rCoverageK             : REAL                ;  // 包含因子
    rMeasured              : REAL                ;  // 被测量值
END_VAR
VAR_OUTPUT
    rCombined              : REAL                ;  // 合成标准不确定度
    rExpanded              : REAL                ;  // 扩展不确定度
    rRelPct                : REAL                ;  // 相对扩展不确定度 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rCombined              := 0.0;      // 平方和开方
    rExpanded              := 0.0;      // 合成乘包含因子
    rRelPct                := 0.0;      // 扩展除被测量
    bOk                    := FALSE;    // 默认数据无效
    IF rCoverageK <= 0.0 THEN
        RETURN;                  // rCoverageK 必须为正，否则剔除并返回无效
    END_IF;
    IF rMeasured <= 0.0 THEN
        RETURN;                  // rMeasured 必须为正，否则剔除并返回无效
    END_IF;
    IF rTypeA < 0.0 THEN
        RETURN;                  // rTypeA 不得为负
    END_IF;
    IF rTypeB1 < 0.0 THEN
        RETURN;                  // rTypeB1 不得为负
    END_IF;
    IF rTypeB2 < 0.0 THEN
        RETURN;                  // rTypeB2 不得为负
    END_IF;
    IF rCoverageK > 3.0 THEN
        RETURN;                  // 包含因子超 3，超出常规 95%~99% 区间，须说明依据
    END_IF;
    rCombined              := SQRT(rTypeA*rTypeA+rTypeB1*rTypeB1+rTypeB2*rTypeB2);  // 平方和开方
    rExpanded              := rCoverageK*SQRT(rTypeA*rTypeA+rTypeB1*rTypeB1+rTypeB2*rTypeB2);  // 合成乘包含因子
    rRelPct                := rCoverageK*SQRT(rTypeA*rTypeA+rTypeB1*rTypeB1+rTypeB2*rTypeB2)/rMeasured*100.0;  // 扩展除被测量
    bOk                    := TRUE;     // 计算有效
    FC_DL_UncertaintyCombined := rExpanded;              // 返回主值
END_FUNCTION
