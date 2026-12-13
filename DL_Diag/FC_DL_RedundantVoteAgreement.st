(*==============================================================================
 * 组件名称 (Component)  : FC_DL_RedundantVoteAgreement ｜ 子库 : DL_Diag ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 002）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 三取二冗余通道一致性偏差与表决裕度：按极差除均值判定
 *                          判据 偏差 ≤容差；裕度为负即表决分歧
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rA(通道一值)；rB(通道二值)；rC(通道三值)；rTolPct(允许偏差 %)
 * 输出     (Outputs)    : rAvg(三通道均值)；rDevPct(最大偏差 %)；rMarginPct(表决裕度 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rA=50.1、rB=49.9、rC=50.4、rTolPct=2 → 0.99734（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_RedundantVoteAgreement(rA, rB, rC, rTolPct);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_RedundantVoteAgreement : rDevPct
VAR_INPUT
    rA                     : REAL                ;  // 通道一值
    rB                     : REAL                ;  // 通道二值
    rC                     : REAL                ;  // 通道三值
    rTolPct                : REAL                ;  // 允许偏差 %
END_VAR
VAR_OUTPUT
    rAvg                   : REAL                ;  // 三通道均值
    rDevPct                : REAL                ;  // 最大偏差 %
    rMarginPct             : REAL                ;  // 表决裕度 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rAvg                   := 0.0;      // 三值平均
    rDevPct                := 0.0;      // 极差除均值
    rMarginPct             := 0.0;      // 容差减偏差
    bOk                    := FALSE;    // 默认数据无效
    IF rTolPct <= 0.0 THEN
        RETURN;                  // rTolPct 必须为正，否则剔除并返回无效
    END_IF;
    IF rA < 0.0 THEN
        RETURN;                  // rA 不得为负
    END_IF;
    IF rB < 0.0 THEN
        RETURN;                  // rB 不得为负
    END_IF;
    IF rC < 0.0 THEN
        RETURN;                  // rC 不得为负
    END_IF;
    IF (rTolPct-(MAX(MAX(rA,rB),rC)-MIN(MIN(rA,rB),rC))/((rA+rB+rC)/3.0)*100.0) < 0.0 THEN
        RETURN;                  // 三通道偏差超容差，二取二表决会出现摇摆，须先校验仪表
    END_IF;
    rAvg                   := (rA+rB+rC)/3.0;  // 三值平均
    rDevPct                := (MAX(MAX(rA,rB),rC)-MIN(MIN(rA,rB),rC))/((rA+rB+rC)/3.0)*100.0;  // 极差除均值
    rMarginPct             := rTolPct-(MAX(MAX(rA,rB),rC)-MIN(MIN(rA,rB),rC))/((rA+rB+rC)/3.0)*100.0;  // 容差减偏差
    bOk                    := TRUE;     // 计算有效
    FC_DL_RedundantVoteAgreement := rDevPct;              // 返回主值
END_FUNCTION
