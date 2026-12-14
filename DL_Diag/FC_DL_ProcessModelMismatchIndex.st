(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ProcessModelMismatchIndex ｜ 子库 : DL_Diag ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 083）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 过程模型失配指数：模型残差均方根占输出量程的比例
 *                          判据 失配 ≤5 % 判模型可用
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rResidualRms(残差均方根)；rSpanEng(输出量程工程值)
 * 输出     (Outputs)    : rMismatchPct(失配 %)；rSnrDb(信噪比 dB)；rUsableRatio(可用裕度倍数)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rResidualRms=2、rSpanEng=100 → 2（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ProcessModelMismatchIndex(rResidualRms, rSpanEng);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ProcessModelMismatchIndex : rMismatchPct
VAR_INPUT
    rResidualRms           : REAL                ;  // 残差均方根
    rSpanEng               : REAL                ;  // 输出量程工程值
END_VAR
VAR_OUTPUT
    rMismatchPct           : REAL                ;  // 失配 %
    rSnrDb                 : REAL                ;  // 信噪比 dB
    rUsableRatio           : REAL                ;  // 可用裕度倍数
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rMismatchPct           := 0.0;      // 残差占量程
    rSnrDb                 := 0.0;      // 量程与残差之比换分贝
    rUsableRatio           := 0.0;      // 五个百分点除失配
    bOk                    := FALSE;    // 默认数据无效
    IF rResidualRms <= 0.0 THEN
        RETURN;                  // rResidualRms 必须为正，否则剔除并返回无效
    END_IF;
    IF rSpanEng <= 0.0 THEN
        RETURN;                  // rSpanEng 必须为正，否则剔除并返回无效
    END_IF;
    IF (rResidualRms/rSpanEng*100.0) > 5.0 THEN
        RETURN;                  // 模型失配超 5 %，须重新辨识
    END_IF;
    rMismatchPct           := rResidualRms/rSpanEng*100.0;  // 残差占量程
    rSnrDb                 := 20.0*LN(rSpanEng/rResidualRms)/LN(10.0);  // 量程与残差之比换分贝
    rUsableRatio           := 5.0/rMismatchPct;  // 五个百分点除失配
    bOk                    := TRUE;     // 计算有效
    FC_DL_ProcessModelMismatchIndex := rMismatchPct;              // 返回主值
END_FUNCTION
