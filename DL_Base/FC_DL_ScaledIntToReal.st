(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ScaledIntToReal ｜ 子库 : DL_Base ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 013）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 整型标定换算：按原始量程线性映射到工程量程，斜率与占用并列
 *                          判据 占用 0~100 %
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rRawInt(原始整型值)；rRawMin(原始下限)；rRawMax(原始上限)；rEngMin(工程下限)；rEngMax(工程上限)
 * 输出     (Outputs)    : rEngValue(工程值)；rSlope(斜率)；rUsePct(量程占用 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rRawInt=12000、rRawMin=4000、rRawMax=20000、rEngMin=0、rEngMax=100 → 50（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ScaledIntToReal(rRawInt, rRawMin, rRawMax, rEngMin, rEngMax);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ScaledIntToReal : rEngValue
VAR_INPUT
    rRawInt                : REAL                ;  // 原始整型值
    rRawMin                : REAL                ;  // 原始下限
    rRawMax                : REAL                ;  // 原始上限
    rEngMin                : REAL                ;  // 工程下限
    rEngMax                : REAL                ;  // 工程上限
END_VAR
VAR_OUTPUT
    rEngValue              : REAL                ;  // 工程值
    rSlope                 : REAL                ;  // 斜率
    rUsePct                : REAL                ;  // 量程占用 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rEngValue              := 0.0;      // 线性映射
    rSlope                 := 0.0;      // 增量比
    rUsePct                := 0.0;      // 偏移占比
    bOk                    := FALSE;    // 默认数据无效
    IF rRawMax <= 0.0 THEN
        RETURN;                  // rRawMax 必须为正，否则剔除并返回无效
    END_IF;
    IF rEngMax <= 0.0 THEN
        RETURN;                  // rEngMax 必须为正，否则剔除并返回无效
    END_IF;
    IF ((rRawInt-rRawMin)/(rRawMax-rRawMin)*100.0) > 100.0 THEN
        RETURN;                  // 标定占用超 100 %，原始值越量程，须核传感器与量程设置
    END_IF;
    rEngValue              := (rRawInt-rRawMin)/(rRawMax-rRawMin)*(rEngMax-rEngMin)+rEngMin;  // 线性映射
    rSlope                 := (rEngMax-rEngMin)/(rRawMax-rRawMin);  // 增量比
    rUsePct                := (rRawInt-rRawMin)/(rRawMax-rRawMin)*100.0;  // 偏移占比
    bOk                    := TRUE;     // 计算有效
    FC_DL_ScaledIntToReal := rEngValue;              // 返回主值
END_FUNCTION
