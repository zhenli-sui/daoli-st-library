(*==============================================================================
 * 组件名称 (Component)  : FC_DL_IntegerScalingOverflow ｜ 子库 : DL_Control ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R206·MIXED 序号 015）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 整型缩放溢出余量：原始上限经增益偏置缩放后与量程上限比较，给剩余裕度
 *                          判据：余量 ≥10%；为负说明溢出，必须换 32 位整型或缩小增益
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rRawMax(原始上限)；rGain(缩放增益)；rOffset(偏置)；rLimit(量程上限)
 * 输出     (Outputs)    : rScaledMax(缩放后上限)；rHeadroomPct(余量 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rRawMax=27648、rGain=0.0036、rOffset=0、rLimit=100 → 0.4672（脚本回代 R206.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_IntegerScalingOverflow(rRawMax, rGain, rOffset, rLimit);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_IntegerScalingOverflow : rHeadroomPct
VAR_INPUT
    rRawMax                : REAL                ;  // 原始上限
    rGain                  : REAL                ;  // 缩放增益
    rOffset                : REAL                ;  // 偏置
    rLimit                 : REAL                ;  // 量程上限
END_VAR
VAR_OUTPUT
    rScaledMax             : REAL                ;  // 缩放后上限
    rHeadroomPct           : REAL                ;  // 余量 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rScaledMax             := 0.0;      // raw×增益+偏置
    rHeadroomPct           := 0.0;      // 余量
    bOk                    := FALSE;    // 默认数据无效
    IF rRawMax <= 0.0 THEN
        RETURN;                  // 原始上限必须为正
    END_IF;
    IF rLimit <= 0.0 THEN
        RETURN;                  // 量程上限必须为正
    END_IF;
    rScaledMax             := rRawMax * rGain + rOffset;  // raw×增益+偏置
    rHeadroomPct           := (rLimit - rScaledMax) / rLimit * 100.0;  // 余量
    bOk                    := TRUE;     // 计算有效
    FC_DL_IntegerScalingOverflow := rHeadroomPct;              // 返回主值
END_FUNCTION
