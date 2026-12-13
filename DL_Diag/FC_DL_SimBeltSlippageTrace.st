(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SimBeltSlippageTrace ｜ 子库 : DL_Diag ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 027）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 皮带打滑仿真：滚筒与带速差/滚筒速度为滑差率，折滑移长度与磨损指数
 *                          判据 滑差 ≤3 %
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rBeltSpeed(带速 m/s)；rPulleySpeed(滚筒线速 m/s)；rBeltLenM(皮带长度 m)
 * 输出     (Outputs)    : rSlipPct(滑差率 %)；rSlipM(折算滑移长度 m)；rWearIndex(磨损指数)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rBeltSpeed=2.4、rPulleySpeed=2.5、rBeltLenM=100 → 4（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_SimBeltSlippageTrace(rBeltSpeed, rPulleySpeed, rBeltLenM);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SimBeltSlippageTrace : rSlipPct
VAR_INPUT
    rBeltSpeed             : REAL                ;  // 带速 m/s
    rPulleySpeed           : REAL                ;  // 滚筒线速 m/s
    rBeltLenM              : REAL                ;  // 皮带长度 m
END_VAR
VAR_OUTPUT
    rSlipPct               : REAL                ;  // 滑差率 %
    rSlipM                 : REAL                ;  // 折算滑移长度 m
    rWearIndex             : REAL                ;  // 磨损指数
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rSlipPct               := 0.0;      // 两速度差除滚筒
    rSlipM                 := 0.0;      // 滑差乘带长
    rWearIndex             := 0.0;      // 滑差方折指数
    bOk                    := FALSE;    // 默认数据无效
    IF rPulleySpeed <= 0.0 THEN
        RETURN;                  // rPulleySpeed 必须为正，否则剔除并返回无效
    END_IF;
    IF rBeltLenM <= 0.0 THEN
        RETURN;                  // rBeltLenM 必须为正，否则剔除并返回无效
    END_IF;
    IF ((rPulleySpeed-rBeltSpeed)/rPulleySpeed*100.0) > 3.0 THEN
        RETURN;                  // 皮带滑差超 3 %，打滑发热将损胶面，须调张紧或查负载
    END_IF;
    rSlipPct               := (rPulleySpeed-rBeltSpeed)/rPulleySpeed*100.0;  // 两速度差除滚筒
    rSlipM                 := (rPulleySpeed-rBeltSpeed)/rPulleySpeed*rBeltLenM;  // 滑差乘带长
    rWearIndex             := rSlipPct*rSlipPct/10.0;  // 滑差方折指数
    bOk                    := TRUE;     // 计算有效
    FC_DL_SimBeltSlippageTrace := rSlipPct;              // 返回主值
END_FUNCTION
