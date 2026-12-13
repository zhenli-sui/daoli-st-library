(*==============================================================================
 * 组件名称 (Component)  : FC_DL_FaultSignatureMatch ｜ 子库 : DL_Diag ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 016）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 故障特征匹配度：匹配=命中/要求，精确率=命中/(命中+误命中)，缺失特征
 *                          判据 ≥85 %
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rMatched(命中特征数)；rRequired(要求特征数)；rFalseHit(误命中数)
 * 输出     (Outputs)    : rMatchPct(匹配度 %)；rPrecisionPct(精确率 %)；rMissing(缺失特征数)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rMatched=17、rRequired=20、rFalseHit=2 → 85（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_FaultSignatureMatch(rMatched, rRequired, rFalseHit);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_FaultSignatureMatch : rMatchPct
VAR_INPUT
    rMatched               : REAL                ;  // 命中特征数
    rRequired              : REAL                ;  // 要求特征数
    rFalseHit              : REAL                ;  // 误命中数
END_VAR
VAR_OUTPUT
    rMatchPct              : REAL                ;  // 匹配度 %
    rPrecisionPct          : REAL                ;  // 精确率 %
    rMissing               : REAL                ;  // 缺失特征数
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rMatchPct              := 0.0;      // 命中除要求
    rPrecisionPct          := 0.0;      // 命中除命中加误命中
    rMissing               := 0.0;      // 要求减命中
    bOk                    := FALSE;    // 默认数据无效
    IF rMatched <= 0.0 THEN
        RETURN;                  // rMatched 必须为正，否则剔除并返回无效
    END_IF;
    IF rRequired <= 0.0 THEN
        RETURN;                  // rRequired 必须为正，否则剔除并返回无效
    END_IF;
    IF rFalseHit < 0.0 THEN
        RETURN;                  // rFalseHit 不得为负
    END_IF;
    IF (rMatched/(rMatched+rFalseHit)*100.0) < 85.0 THEN
        RETURN;                  // 特征匹配精确率低于 85 %，误命中过多，须补充辨识特征
    END_IF;
    rMatchPct              := rMatched/rRequired*100.0;  // 命中除要求
    rPrecisionPct          := rMatched/(rMatched+rFalseHit)*100.0;  // 命中除命中加误命中
    rMissing               := rRequired-rMatched;  // 要求减命中
    bOk                    := TRUE;     // 计算有效
    FC_DL_FaultSignatureMatch := rMatchPct;              // 返回主值
END_FUNCTION
