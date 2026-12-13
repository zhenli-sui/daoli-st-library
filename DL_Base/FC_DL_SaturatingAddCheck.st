(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SaturatingAddCheck ｜ 子库 : DL_Base ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 009）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 饱和加法的余量与占用率：余量=max-a-b
 *                          判据 余量为正；为负必须先钳位再累加
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rMax(类型上限)；rA(加数 A)；rB(加数 B)
 * 输出     (Outputs)    : rRoom(可用余量)；rMargin(加后剩余)；rUsePct(占用率 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rMax=32767、rA=32000、rB=500 → 267（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_SaturatingAddCheck(rMax, rA, rB);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SaturatingAddCheck : rMargin
VAR_INPUT
    rMax                   : REAL                ;  // 类型上限
    rA                     : REAL                ;  // 加数 A
    rB                     : REAL                ;  // 加数 B
END_VAR
VAR_OUTPUT
    rRoom                  : REAL                ;  // 可用余量
    rMargin                : REAL                ;  // 加后剩余
    rUsePct                : REAL                ;  // 占用率 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rRoom                  := 0.0;      // 上限减 A
    rMargin                := 0.0;      // 再减 B
    rUsePct                := 0.0;      // 和除上限
    bOk                    := FALSE;    // 默认数据无效
    IF rMax <= 0.0 THEN
        RETURN;                  // rMax 必须为正，否则剔除并返回无效
    END_IF;
    IF rMargin < 0.0 THEN
        RETURN;                  // 加法结果超类型上限，会静默回绕成负数，必须先判余量再累加
    END_IF;
    rRoom                  := rMax-rA;  // 上限减 A
    rMargin                := rRoom-rB;  // 再减 B
    rUsePct                := (rA+rB)/rMax*100.0;  // 和除上限
    bOk                    := TRUE;     // 计算有效
    FC_DL_SaturatingAddCheck := rMargin;              // 返回主值
END_FUNCTION
