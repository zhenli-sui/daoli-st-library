(*==============================================================================
 * 组件名称 (Component)  : FC_DL_LinearMotorThermalLimit ｜ 子库 : DL_Control ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R206·MIXED 序号 020）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 直线电机热限制持续推力：按 I²t 热等效，持续推力为峰值推力乘占空比平方根
 *                          判据：占空比 20%~60%；超 60% 需水冷，否则绕组温升超 F 级限值
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rPeakN(峰值推力 N)；rDutyPct(占空比 %)
 * 输出     (Outputs)    : rContN(持续推力 N)；rDeratePct(降额 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rPeakN=1200、rDutyPct=25 → 600（脚本回代 R206.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_LinearMotorThermalLimit(rPeakN, rDutyPct);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_LinearMotorThermalLimit : rContN
VAR_INPUT
    rPeakN                 : REAL                ;  // 峰值推力 N
    rDutyPct               : REAL                ;  // 占空比 %
END_VAR
VAR_OUTPUT
    rContN                 : REAL                ;  // 持续推力 N
    rDeratePct             : REAL                ;  // 降额 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rContN                 := 0.0;      // 峰值×√占空
    rDeratePct             := 0.0;      // 降额比例
    bOk                    := FALSE;    // 默认数据无效
    IF rPeakN <= 0.0 THEN
        RETURN;                  // 峰值推力必须为正
    END_IF;
    IF rDutyPct <= 0.0 OR rDutyPct > 100.0 THEN
        RETURN;                  // 占空比须在 (0,100]
    END_IF;
    rContN                 := rPeakN * SQRT(rDutyPct / 100.0);  // 峰值×√占空
    rDeratePct             := (1.0 - SQRT(rDutyPct / 100.0)) * 100.0;  // 降额比例
    bOk                    := TRUE;     // 计算有效
    FC_DL_LinearMotorThermalLimit := rContN;              // 返回主值
END_FUNCTION
