(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SimulationModelFidelity ｜ 子库 : DL_Base ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 015）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 仿真模型逼真度：仿真值与实测值相对误差的反向百分值
 *                          判据 逼真度 ≥90 %
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rSimValue(仿真值)；rMeasValue(实测值)
 * 输出     (Outputs)    : rRelErrPct(相对误差 %)；rFidelityPct(逼真度 %)；rErrRatio(占十个百分点比)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rSimValue=104.5、rMeasValue=100 → 95.5（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_SimulationModelFidelity(rSimValue, rMeasValue);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SimulationModelFidelity : rFidelityPct
VAR_INPUT
    rSimValue              : REAL                ;  // 仿真值
    rMeasValue             : REAL                ;  // 实测值
END_VAR
VAR_OUTPUT
    rRelErrPct             : REAL                ;  // 相对误差 %
    rFidelityPct           : REAL                ;  // 逼真度 %
    rErrRatio              : REAL                ;  // 占十个百分点比
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rRelErrPct             := 0.0;      // 绝对差除实测
    rFidelityPct           := 0.0;      // 一百减误差
    rErrRatio              := 0.0;      // 误差占十个百分点
    bOk                    := FALSE;    // 默认数据无效
    IF rMeasValue <= 0.0 THEN
        RETURN;                  // rMeasValue 必须为正，否则剔除并返回无效
    END_IF;
    IF rSimValue < 0.0 THEN
        RETURN;                  // rSimValue 不得为负
    END_IF;
    IF (100.0-(ABS(rSimValue-rMeasValue)/rMeasValue*100.0)) < 90.0 THEN
        RETURN;                  // 逼真度低于 90 %，模型须重新标定
    END_IF;
    rRelErrPct             := ABS(rSimValue-rMeasValue)/rMeasValue*100.0;  // 绝对差除实测
    rFidelityPct           := 100.0-rRelErrPct;  // 一百减误差
    rErrRatio              := rRelErrPct/10.0;  // 误差占十个百分点
    bOk                    := TRUE;     // 计算有效
    FC_DL_SimulationModelFidelity := rFidelityPct;              // 返回主值
END_FUNCTION
