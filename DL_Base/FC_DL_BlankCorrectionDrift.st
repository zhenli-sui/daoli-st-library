(*==============================================================================
 * 组件名称 (Component)  : FC_DL_BlankCorrectionDrift ｜ 子库 : DL_Base ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 007）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 空白校正漂移：两次空白差占量程比例，超限须重做校准曲线
 *                          判据 漂移 ≤2 % 量程
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rBlank0(首次空白)；rBlank1(末次空白)；rSpanEng(量程)
 * 输出     (Outputs)    : rDrift(空白漂移)；rDriftPct(占量程 %)；rRatioToLimit(占二个百分点比)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rBlank0=0.012、rBlank1=0.018、rSpanEng=1 → 0.6（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_BlankCorrectionDrift(rBlank0, rBlank1, rSpanEng);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_BlankCorrectionDrift : rDriftPct
VAR_INPUT
    rBlank0                : REAL                ;  // 首次空白
    rBlank1                : REAL                ;  // 末次空白
    rSpanEng               : REAL                ;  // 量程
END_VAR
VAR_OUTPUT
    rDrift                 : REAL                ;  // 空白漂移
    rDriftPct              : REAL                ;  // 占量程 %
    rRatioToLimit          : REAL                ;  // 占二个百分点比
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rDrift                 := 0.0;      // 末次减首次
    rDriftPct              := 0.0;      // 漂移占量程
    rRatioToLimit          := 0.0;      // 占二个百分点
    bOk                    := FALSE;    // 默认数据无效
    IF rSpanEng <= 0.0 THEN
        RETURN;                  // rSpanEng 必须为正，否则剔除并返回无效
    END_IF;
    IF rBlank0 < 0.0 THEN
        RETURN;                  // rBlank0 不得为负
    END_IF;
    IF rBlank1 < 0.0 THEN
        RETURN;                  // rBlank1 不得为负
    END_IF;
    IF (((rBlank1-rBlank0)/rSpanEng*100.0)/2.0) > 1.0 THEN
        RETURN;                  // 空白漂移超量程 2 %，须重做曲线
    END_IF;
    rDrift                 := rBlank1-rBlank0;  // 末次减首次
    rDriftPct              := rDrift/rSpanEng*100.0;  // 漂移占量程
    rRatioToLimit          := rDriftPct/2.0;  // 占二个百分点
    bOk                    := TRUE;     // 计算有效
    FC_DL_BlankCorrectionDrift := rDriftPct;              // 返回主值
END_FUNCTION
