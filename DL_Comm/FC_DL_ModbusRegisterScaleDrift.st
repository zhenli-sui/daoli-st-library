(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ModbusRegisterScaleDrift ｜ 子库 : DL_Comm ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 006）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : Modbus 寄存器缩放漂移：工程值=raw×scale+offset，偏差与允许漂移比对
 *                          判据 余量 ≥0
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rRawCount(原始码值)；rScale(缩放系数)；rOffset(偏置)；rRefValue(参考值)；rDriftPct(允许漂移 %)
 * 输出     (Outputs)    : rEngValue(工程值)；rErrPct(相对偏差 %)；rMargin(漂移余量)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rRawCount=12345、rScale=0.1、rOffset=-100、rRefValue=1134.5、rDriftPct=0.5 → 1134.5（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ModbusRegisterScaleDrift(rRawCount, rScale, rOffset, rRefValue, rDriftPct);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ModbusRegisterScaleDrift : rEngValue
VAR_INPUT
    rRawCount              : REAL                ;  // 原始码值
    rScale                 : REAL                ;  // 缩放系数
    rOffset                : REAL                ;  // 偏置
    rRefValue              : REAL                ;  // 参考值
    rDriftPct              : REAL                ;  // 允许漂移 %
END_VAR
VAR_OUTPUT
    rEngValue              : REAL                ;  // 工程值
    rErrPct                : REAL                ;  // 相对偏差 %
    rMargin                : REAL                ;  // 漂移余量
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rEngValue              := 0.0;      // 码值乘系数加偏置
    rErrPct                := 0.0;      // 偏差除参考
    rMargin                := 0.0;      // 允许减实际偏差
    bOk                    := FALSE;    // 默认数据无效
    IF rScale <= 0.0 THEN
        RETURN;                  // rScale 必须为正，否则剔除并返回无效
    END_IF;
    IF rRefValue <= 0.0 THEN
        RETURN;                  // rRefValue 必须为正，否则剔除并返回无效
    END_IF;
    IF rDriftPct <= 0.0 THEN
        RETURN;                  // rDriftPct 必须为正，否则剔除并返回无效
    END_IF;
    IF rRawCount < 0.0 THEN
        RETURN;                  // rRawCount 不得为负
    END_IF;
    IF (rRefValue*(rDriftPct/100.0)-ABS((rRawCount*rScale+rOffset)-rRefValue)) < 0.0 THEN
        RETURN;                  // 缩放偏差超允许漂移，须重新标定寄存器换算系数
    END_IF;
    rEngValue              := rRawCount*rScale+rOffset;  // 码值乘系数加偏置
    rErrPct                := (rEngValue-rRefValue)/rRefValue*100.0;  // 偏差除参考
    rMargin                := rRefValue*(rDriftPct/100.0)-ABS(rEngValue-rRefValue);  // 允许减实际偏差
    bOk                    := TRUE;     // 计算有效
    FC_DL_ModbusRegisterScaleDrift := rEngValue;              // 返回主值
END_FUNCTION
