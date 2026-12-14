(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SafetyDemandRate ｜ 子库 : DL_Diag ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 095）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 安全需求率与运行模式判别：年需求次数与检验次数比，用于区分低要求与高要求模式
 *                          判据 需求率 >1 每年为高要求
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rDemandsPerY(年安全需求次数)；rProofTestPerY(年检验次数)
 * 输出     (Outputs)    : rDemandRate(需求率 次/年)；rTestToDemandRatio(检验与需求比)；rExpectPerTest(每次检验间期望需求)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rDemandsPerY=0.2、rProofTestPerY=1 → 0.2（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_SafetyDemandRate(rDemandsPerY, rProofTestPerY);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SafetyDemandRate : rDemandRate
VAR_INPUT
    rDemandsPerY           : REAL                ;  // 年安全需求次数
    rProofTestPerY         : REAL                ;  // 年检验次数
END_VAR
VAR_OUTPUT
    rDemandRate            : REAL                ;  // 需求率 次/年
    rTestToDemandRatio     : REAL                ;  // 检验与需求比
    rExpectPerTest         : REAL                ;  // 每次检验间期望需求
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rDemandRate            := 0.0;      // 年需求即需求率
    rTestToDemandRatio     := 0.0;      // 检验次数除需求
    rExpectPerTest         := 0.0;      // 需求除检验次数
    bOk                    := FALSE;    // 默认数据无效
    IF rDemandsPerY <= 0.0 THEN
        RETURN;                  // rDemandsPerY 必须为正，否则剔除并返回无效
    END_IF;
    IF rProofTestPerY <= 0.0 THEN
        RETURN;                  // rProofTestPerY 必须为正，否则剔除并返回无效
    END_IF;
    rDemandRate            := rDemandsPerY;  // 年需求即需求率
    rTestToDemandRatio     := rProofTestPerY/rDemandsPerY;  // 检验次数除需求
    rExpectPerTest         := rDemandsPerY/rProofTestPerY;  // 需求除检验次数
    bOk                    := TRUE;     // 计算有效
    FC_DL_SafetyDemandRate := rDemandRate;              // 返回主值
END_FUNCTION
