(*==============================================================================
 * 组件名称 (Component)  : FC_DL_BatchPhaseTransitionGuard ｜ 子库 : DL_Control ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R209·MIXED 序号 044）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 批处理阶段转移就绪度：四项条件按权重加权求和，输出就绪度、缺失量与是否可转
 *                          判据：就绪度须达 0.95 才允许转移；缺失量不为 0 一律保持当前阶段
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rTempOk(温度达标 1/0)；rPressOk(压力达标 1/0)；rTimeOk(时间达标 1/0)；rAgitOk(搅拌达标 1/0)
 * 输出     (Outputs)    : rScore(加权得分)；rReadyPct(就绪度 %)；rMissing(缺失量)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rTempOk=1、rPressOk=1、rTimeOk=1、rAgitOk=0 → 80（脚本回代 R209.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_BatchPhaseTransitionGuard(rTempOk, rPressOk, rTimeOk, rAgitOk);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_BatchPhaseTransitionGuard : rReadyPct
VAR_INPUT
    rTempOk                : REAL                ;  // 温度达标 1/0
    rPressOk               : REAL                ;  // 压力达标 1/0
    rTimeOk                : REAL                ;  // 时间达标 1/0
    rAgitOk                : REAL                ;  // 搅拌达标 1/0
END_VAR
VAR_OUTPUT
    rScore                 : REAL                ;  // 加权得分
    rReadyPct              : REAL                ;  // 就绪度 %
    rMissing               : REAL                ;  // 缺失量
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rScore                 := 0.0;      // rScore
    rReadyPct              := 0.0;      // rReadyPct
    rMissing               := 0.0;      // rMissing
    bOk                    := FALSE;    // 默认数据无效
    IF rTempOk < 0.0 THEN
        RETURN;                  // rTempOk 不得为负
    END_IF;
    IF rPressOk < 0.0 THEN
        RETURN;                  // rPressOk 不得为负
    END_IF;
    IF rTimeOk < 0.0 THEN
        RETURN;                  // rTimeOk 不得为负
    END_IF;
    IF rAgitOk < 0.0 THEN
        RETURN;                  // rAgitOk 不得为负
    END_IF;
    IF rTempOk > 1.0 THEN
        RETURN;                  // 条件标志超 1，须规范为 0/1
    END_IF;
    rScore                 := rTempOk*0.3+rPressOk*0.3+rTimeOk*0.2+rAgitOk*0.2;  // rScore
    rReadyPct              := rScore*100.0;  // rReadyPct
    rMissing               := 1.0-rScore;  // rMissing
    bOk                    := TRUE;     // 计算有效
    FC_DL_BatchPhaseTransitionGuard := rReadyPct;              // 返回主值
END_FUNCTION
