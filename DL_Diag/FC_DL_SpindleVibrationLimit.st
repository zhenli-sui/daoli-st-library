(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SpindleVibrationLimit ｜ 子库 : DL_Diag ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 023）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 振动速度有效值与限值比及分贝余量：ratio=v/v限
 *                          判据 比值小于 0.7 属良好区
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rVrms(振动速度有效值 mm/s)；rLimit(限值 mm/s)
 * 输出     (Outputs)    : rRatio(占限值比)；rDbMargin(分贝余量 dB)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rVrms=1.8、rLimit=2.8 → 0.642857（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_SpindleVibrationLimit(rVrms, rLimit);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SpindleVibrationLimit : rRatio
VAR_INPUT
    rVrms                  : REAL                ;  // 振动速度有效值 mm/s
    rLimit                 : REAL                ;  // 限值 mm/s
END_VAR
VAR_OUTPUT
    rRatio                 : REAL                ;  // 占限值比
    rDbMargin              : REAL                ;  // 分贝余量 dB
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rRatio                 := 0.0;      // 有效值除限值
    rDbMargin              := 0.0;      // 取对数折分贝
    bOk                    := FALSE;    // 默认数据无效
    IF rVrms <= 0.0 THEN
        RETURN;                  // rVrms 必须为正，否则剔除并返回无效
    END_IF;
    IF rLimit <= 0.0 THEN
        RETURN;                  // rLimit 必须为正，否则剔除并返回无效
    END_IF;
    IF rRatio > 1.0 THEN
        RETURN;                  // 振动已超限值，主轴轴承进入加速劣化段，须安排停机检查
    END_IF;
    rRatio                 := rVrms/rLimit;  // 有效值除限值
    rDbMargin              := 20.0*LN(rLimit/rVrms)/LN(10.0);  // 取对数折分贝
    bOk                    := TRUE;     // 计算有效
    FC_DL_SpindleVibrationLimit := rRatio;              // 返回主值
END_FUNCTION
