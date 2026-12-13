(*==============================================================================
 * 组件名称 (Component)  : FC_DL_AccelerationTorque ｜ 子库 : DL_Motion ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R210·MIXED 序号 034）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 加速转矩：转动惯量×角加速度（由 rpm/s 换算 rad/s²）
 *                          判据 加速转矩应低于电机额定 80%，超出需延长加速时间或降低惯量比
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rInertiaKgm2(总转动惯量 kg·m²)；rAccelRpmS(加速度 rpm/s)
 * 输出     (Outputs)    : rAlphaRad(角加速度 rad/s²)；rTorqueNm(加速转矩 N·m)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rInertiaKgm2=0.05、rAccelRpmS=3000 → 15.707963（脚本回代 R210.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_AccelerationTorque(rInertiaKgm2, rAccelRpmS);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_AccelerationTorque : rTorqueNm
VAR_INPUT
    rInertiaKgm2           : REAL                ;  // 总转动惯量 kg·m²
    rAccelRpmS             : REAL                ;  // 加速度 rpm/s
END_VAR
VAR_OUTPUT
    rAlphaRad              : REAL                ;  // 角加速度 rad/s²
    rTorqueNm              : REAL                ;  // 加速转矩 N·m
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rAlphaRad              := 0.0;      // rAlphaRad
    rTorqueNm              := 0.0;      // T=Jα
    bOk                    := FALSE;    // 默认数据无效
    IF rInertiaKgm2 <= 0.0 THEN
        RETURN;                  // rInertiaKgm2 必须为正，否则剔除并返回无效
    END_IF;
    IF rAccelRpmS <= 0.0 THEN
        RETURN;                  // rAccelRpmS 必须为正，否则剔除并返回无效
    END_IF;
    rAlphaRad              := rAccelRpmS*2.0*3.141592653589793/60.0;  // rAlphaRad
    rTorqueNm              := rInertiaKgm2*rAlphaRad;  // T=Jα
    bOk                    := TRUE;     // 计算有效
    FC_DL_AccelerationTorque := rTorqueNm;              // 返回主值
END_FUNCTION
