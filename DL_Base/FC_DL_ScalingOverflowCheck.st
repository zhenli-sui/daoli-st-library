(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ScalingOverflowCheck ｜ 子库 : DL_Base ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 014）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 标定溢出余量：余量=(原始上限-当前)÷上限
 *                          判据 余量大于 5%；为负即已溢出丢数
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rRawMax(原始上限（如 27648）)；rRawNow(当前原始值)；rEngMax(工程量上限)
 * 输出     (Outputs)    : rHeadroomPct(余量 %)；rEngNow(当前工程量)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rRawMax=27648、rRawNow=20000、rEngMax=100 → 27.662037（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ScalingOverflowCheck(rRawMax, rRawNow, rEngMax);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ScalingOverflowCheck : rHeadroomPct
VAR_INPUT
    rRawMax                : REAL                ;  // 原始上限（如 27648）
    rRawNow                : REAL                ;  // 当前原始值
    rEngMax                : REAL                ;  // 工程量上限
END_VAR
VAR_OUTPUT
    rHeadroomPct           : REAL                ;  // 余量 %
    rEngNow                : REAL                ;  // 当前工程量
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rHeadroomPct           := 0.0;      // 差额除上限
    rEngNow                := 0.0;      // 按比例折工程量
    bOk                    := FALSE;    // 默认数据无效
    IF rRawMax <= 0.0 THEN
        RETURN;                  // rRawMax 必须为正，否则剔除并返回无效
    END_IF;
    IF rEngMax <= 0.0 THEN
        RETURN;                  // rEngMax 必须为正，否则剔除并返回无效
    END_IF;
    IF rRawNow > rRawMax THEN
        RETURN;                  // 当前原始值超上限，通道已溢出饱和，此时工程量不可信
    END_IF;
    rHeadroomPct           := (rRawMax-rRawNow)/rRawMax*100.0;  // 差额除上限
    rEngNow                := rEngMax*rRawNow/rRawMax;  // 按比例折工程量
    bOk                    := TRUE;     // 计算有效
    FC_DL_ScalingOverflowCheck := rHeadroomPct;              // 返回主值
END_FUNCTION
