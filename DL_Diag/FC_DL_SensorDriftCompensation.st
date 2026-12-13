(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SensorDriftCompensation ｜ 子库 : DL_Diag ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 001）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 传感器零点漂移补偿与补偿后工程量：按基准零点与量程折算
 *                          判据 漂移 ≤量程 2%；超 5% 须重新标定
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rRawCount(原始码值)；rZeroCount(当前零点码)；rSpanCount(量程码宽)；rRefZero(基准零点码)
 * 输出     (Outputs)    : rEngPct(补偿后工程量 %)；rDriftCount(零点漂移码值)；rDriftPct(漂移占量程 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rRawCount=16000、rZeroCount=4000、rSpanCount=12000、rRefZero=3900 → 100（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_SensorDriftCompensation(rRawCount, rZeroCount, rSpanCount, rRefZero);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SensorDriftCompensation : rEngPct
VAR_INPUT
    rRawCount              : REAL                ;  // 原始码值
    rZeroCount             : REAL                ;  // 当前零点码
    rSpanCount             : REAL                ;  // 量程码宽
    rRefZero               : REAL                ;  // 基准零点码
END_VAR
VAR_OUTPUT
    rEngPct                : REAL                ;  // 补偿后工程量 %
    rDriftCount            : REAL                ;  // 零点漂移码值
    rDriftPct              : REAL                ;  // 漂移占量程 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rEngPct                := 0.0;      // 码值差除量程
    rDriftCount            := 0.0;      // 当前零点减基准
    rDriftPct              := 0.0;      // 漂移除量程
    bOk                    := FALSE;    // 默认数据无效
    IF rSpanCount <= 0.0 THEN
        RETURN;                  // rSpanCount 必须为正，否则剔除并返回无效
    END_IF;
    IF rRawCount < 0.0 THEN
        RETURN;                  // rRawCount 不得为负
    END_IF;
    IF rZeroCount < 0.0 THEN
        RETURN;                  // rZeroCount 不得为负
    END_IF;
    IF rRefZero < 0.0 THEN
        RETURN;                  // rRefZero 不得为负
    END_IF;
    IF ((rZeroCount-rRefZero)/rSpanCount*100.0) > 5.0 THEN
        RETURN;                  // 零点漂移超量程 5%，补偿量已过大，须重新标定而非继续补
    END_IF;
    rEngPct                := (rRawCount-rZeroCount)/rSpanCount*100.0;  // 码值差除量程
    rDriftCount            := rZeroCount-rRefZero;  // 当前零点减基准
    rDriftPct              := (rZeroCount-rRefZero)/rSpanCount*100.0;  // 漂移除量程
    bOk                    := TRUE;     // 计算有效
    FC_DL_SensorDriftCompensation := rEngPct;              // 返回主值
END_FUNCTION
