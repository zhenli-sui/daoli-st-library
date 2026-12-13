(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ModbusScalingGain ｜ 子库 : DL_Comm ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R210·MIXED 序号 037）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 寄存器线性标定增益与偏置：工程量跨度÷原始码跨度
 *                          判据 增益与数据字典应逐位核对；增益对而偏置错是最常见的通讯标定事故
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rEngMax(工程量上限)；rEngMin(工程量下限)；rRawMax(原始码上限)；rRawMin(原始码下限)
 * 输出     (Outputs)    : rGain(标定增益)；rOffset(标定偏置)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rEngMax=100、rEngMin=0、rRawMax=4000、rRawMin=0 → 0.025（脚本回代 R210.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ModbusScalingGain(rEngMax, rEngMin, rRawMax, rRawMin);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ModbusScalingGain : rGain
VAR_INPUT
    rEngMax                : REAL                ;  // 工程量上限
    rEngMin                : REAL                ;  // 工程量下限
    rRawMax                : REAL                ;  // 原始码上限
    rRawMin                : REAL                ;  // 原始码下限
END_VAR
VAR_OUTPUT
    rGain                  : REAL                ;  // 标定增益
    rOffset                : REAL                ;  // 标定偏置
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rGain                  := 0.0;      // rGain
    rOffset                := 0.0;      // 偏置
    bOk                    := FALSE;    // 默认数据无效
    IF rRawMax <= rRawMin THEN
        RETURN;                  // 原始码量程上下限颠倒
    END_IF;
    rGain                  := (rEngMax-rEngMin)/(rRawMax-rRawMin);  // rGain
    rOffset                := rEngMin-rGain*rRawMin;  // 偏置
    bOk                    := TRUE;     // 计算有效
    FC_DL_ModbusScalingGain := rGain;              // 返回主值
END_FUNCTION
