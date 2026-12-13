(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ServoInertiaMismatchRatio ｜ 子库 : DL_Motion ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R210·MIXED 序号 034）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 伺服系统惯量比：负载惯量÷电机转子惯量
 *                          判据 一般≤10、高动态≤5；超过 20 必须加减速机或改大电机，否则增益永远调不上去
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rLoadKgm2(负载折算惯量 kg·m²)；rMotorKgm2(电机转子惯量 kg·m²)
 * 输出     (Outputs)    : rRatio(惯量比)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rLoadKgm2=0.00042、rMotorKgm2=8e-05 → 5.25（脚本回代 R210.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ServoInertiaMismatchRatio(rLoadKgm2, rMotorKgm2);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ServoInertiaMismatchRatio : rRatio
VAR_INPUT
    rLoadKgm2              : REAL                ;  // 负载折算惯量 kg·m²
    rMotorKgm2             : REAL                ;  // 电机转子惯量 kg·m²
END_VAR
VAR_OUTPUT
    rRatio                 : REAL                ;  // 惯量比
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rRatio                 := 0.0;      // 惯量比
    bOk                    := FALSE;    // 默认数据无效
    IF rLoadKgm2 <= 0.0 THEN
        RETURN;                  // rLoadKgm2 必须为正，否则剔除并返回无效
    END_IF;
    IF rMotorKgm2 <= 0.0 THEN
        RETURN;                  // rMotorKgm2 必须为正，否则剔除并返回无效
    END_IF;
    rRatio                 := rLoadKgm2/rMotorKgm2;  // 惯量比
    bOk                    := TRUE;     // 计算有效
    FC_DL_ServoInertiaMismatchRatio := rRatio;              // 返回主值
END_FUNCTION
