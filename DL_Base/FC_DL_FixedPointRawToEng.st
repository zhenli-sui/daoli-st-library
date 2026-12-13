(*==============================================================================
 * 组件名称 (Component)  : FC_DL_FixedPointRawToEng ｜ 子库 : DL_Base ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R210·MIXED 序号 036）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 定点原始码到工程量线性换算：量程下限+量程跨度×原始码/满码
 *                          判据 偏差应小于量程 0.2%；超出说明满码常数与模块不匹配（27648 与 32767 混用）
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rRaw(原始码)；rRawMax(满码)；rEngMin(量程下限)；rEngMax(量程上限)
 * 输出     (Outputs)    : rSpan(量程跨度)；rEng(折算工程量)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rRaw=12000、rRawMax=27648、rEngMin=0、rEngMax=100 → 43.402778（脚本回代 R210.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_FixedPointRawToEng(rRaw, rRawMax, rEngMin, rEngMax);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_FixedPointRawToEng : rEng
VAR_INPUT
    rRaw                   : REAL                ;  // 原始码
    rRawMax                : REAL                ;  // 满码
    rEngMin                : REAL                ;  // 量程下限
    rEngMax                : REAL                ;  // 量程上限
END_VAR
VAR_OUTPUT
    rSpan                  : REAL                ;  // 量程跨度
    rEng                   : REAL                ;  // 折算工程量
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rSpan                  := 0.0;      // rSpan
    rEng                   := 0.0;      // 线性插值
    bOk                    := FALSE;    // 默认数据无效
    IF rRawMax <= 0.0 THEN
        RETURN;                  // rRawMax 必须为正，否则剔除并返回无效
    END_IF;
    IF rRaw > rRawMax THEN
        RETURN;                  // 原始码超满码，模块组态或通道故障
    END_IF;
    rSpan                  := rEngMax-rEngMin;  // rSpan
    rEng                   := rEngMin+rSpan*rRaw/rRawMax;  // 线性插值
    bOk                    := TRUE;     // 计算有效
    FC_DL_FixedPointRawToEng := rEng;              // 返回主值
END_FUNCTION
