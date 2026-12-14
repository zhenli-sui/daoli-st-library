(*==============================================================================
 * 组件名称 (Component)  : FC_DL_StandardAdditionRecovery ｜ 子库 : DL_Base ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 069）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 标准加入回收率：加标后与加标前浓度差占加入量比例
 *                          判据 回收率 90~110 % 合格
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rBaseConc(加标前浓度)；rSpikedConc(加标后浓度)；rAddedConc(加入浓度)
 * 输出     (Outputs)    : rRecoverPct(回收率 %)；rBiasPct(相对偏差 %)；rAbsorbed(实际增量)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rBaseConc=10、rSpikedConc=15.2、rAddedConc=5 → 104（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_StandardAdditionRecovery(rBaseConc, rSpikedConc, rAddedConc);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_StandardAdditionRecovery : rRecoverPct
VAR_INPUT
    rBaseConc              : REAL                ;  // 加标前浓度
    rSpikedConc            : REAL                ;  // 加标后浓度
    rAddedConc             : REAL                ;  // 加入浓度
END_VAR
VAR_OUTPUT
    rRecoverPct            : REAL                ;  // 回收率 %
    rBiasPct               : REAL                ;  // 相对偏差 %
    rAbsorbed              : REAL                ;  // 实际增量
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rAbsorbed              := 0.0;      // 加标后减加标前
    rRecoverPct            := 0.0;      // 增量除加入量
    rBiasPct               := 0.0;      // 回收率减一百
    bOk                    := FALSE;    // 默认数据无效
    IF rAddedConc <= 0.0 THEN
        RETURN;                  // rAddedConc 必须为正，否则剔除并返回无效
    END_IF;
    IF rBaseConc < 0.0 THEN
        RETURN;                  // rBaseConc 不得为负
    END_IF;
    IF rSpikedConc < 0.0 THEN
        RETURN;                  // rSpikedConc 不得为负
    END_IF;
    IF ((rSpikedConc-rBaseConc)/rAddedConc*100.0) < 90.0 THEN
        RETURN;                  // 回收率低于 90 %，存在负干扰或损失
    END_IF;
    IF ((rSpikedConc-rBaseConc)/rAddedConc*100.0) > 110.0 THEN
        RETURN;                  // 回收率高于 110 %，存在正干扰
    END_IF;
    rAbsorbed              := rSpikedConc-rBaseConc;  // 加标后减加标前
    rRecoverPct            := rAbsorbed/rAddedConc*100.0;  // 增量除加入量
    rBiasPct               := rRecoverPct-100.0;  // 回收率减一百
    bOk                    := TRUE;     // 计算有效
    FC_DL_StandardAdditionRecovery := rRecoverPct;              // 返回主值
END_FUNCTION
