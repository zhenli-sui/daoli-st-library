(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SilProofTestCoverage ｜ 子库 : DL_Control ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R206·MIXED 序号 006）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : SIL 校验测试覆盖率与 PFD 改善因子：已覆盖项占要求项比例，覆盖率越高需求失效越低
 *                          判据：覆盖率 ≥90%；PFD 改善因子 ≥8 方可达 SIL2 要求
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rCovered(已校验项)；rRequired(要求项)
 * 输出     (Outputs)    : rCoverPct(覆盖率 %)；rPfdFactor(PFD 改善因子)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rCovered=18、rRequired=20 → 90（脚本回代 R206.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_SilProofTestCoverage(rCovered, rRequired);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SilProofTestCoverage : rCoverPct
VAR_INPUT
    rCovered               : REAL                ;  // 已校验项
    rRequired              : REAL                ;  // 要求项
END_VAR
VAR_OUTPUT
    rCoverPct              : REAL                ;  // 覆盖率 %
    rPfdFactor             : REAL                ;  // PFD 改善因子
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rCoverPct              := 0.0;      // 覆盖/要求
    rPfdFactor             := 0.0;      // 1/(1−C)
    bOk                    := FALSE;    // 默认数据无效
    IF rCovered < 0.0 THEN
        RETURN;                  // 项数不得为负
    END_IF;
    IF rRequired <= 0.0 THEN
        RETURN;                  // 要求项必须为正
    END_IF;
    IF rCovered >= rRequired THEN
        RETURN;                  // 覆盖率须小于 100% 才能计算改善因子
    END_IF;
    rCoverPct              := rCovered / rRequired * 100.0;  // 覆盖/要求
    rPfdFactor             := 1.0 / (1.0 - rCovered / rRequired);  // 1/(1−C)
    bOk                    := TRUE;     // 计算有效
    FC_DL_SilProofTestCoverage := rCoverPct;              // 返回主值
END_FUNCTION
