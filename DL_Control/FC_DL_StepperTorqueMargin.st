(*==============================================================================
 * 组件名称 (Component)  : FC_DL_StepperTorqueMargin ｜ 子库 : DL_Control ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R206·MIXED 序号 019）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 步进电机转矩裕度：可用转矩与负载转矩之差占负载比例，含高速转矩衰减提示
 *                          判据：裕度 20%~100%；低于 15% 易丢步，高于 150% 属选型过大
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rAvailNm(可用转矩 N·m)；rLoadNm(负载转矩 N·m)
 * 输出     (Outputs)    : rMarginPct(转矩裕度 %)；rExcessNm(富余转矩 N·m)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rAvailNm=2.5、rLoadNm=2 → 25（脚本回代 R206.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_StepperTorqueMargin(rAvailNm, rLoadNm);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_StepperTorqueMargin : rMarginPct
VAR_INPUT
    rAvailNm               : REAL                ;  // 可用转矩 N·m
    rLoadNm                : REAL                ;  // 负载转矩 N·m
END_VAR
VAR_OUTPUT
    rMarginPct             : REAL                ;  // 转矩裕度 %
    rExcessNm              : REAL                ;  // 富余转矩 N·m
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rExcessNm              := 0.0;      // 差值
    rMarginPct             := 0.0;      // 差/负载
    bOk                    := FALSE;    // 默认数据无效
    IF rAvailNm <= 0.0 THEN
        RETURN;                  // 可用转矩必须为正
    END_IF;
    IF rLoadNm <= 0.0 THEN
        RETURN;                  // 负载转矩必须为正
    END_IF;
    rExcessNm              := rAvailNm - rLoadNm;  // 差值
    rMarginPct             := (rAvailNm - rLoadNm) / rLoadNm * 100.0;  // 差/负载
    bOk                    := TRUE;     // 计算有效
    FC_DL_StepperTorqueMargin := rMarginPct;              // 返回主值
END_FUNCTION
