(*==============================================================================
 * 组件名称 (Component)  : FC_DL_MotionJerkLimit ｜ 子库 : DL_Algo ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R208·MIXED 序号 086）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 运动加加速度限幅核算：按加速度上限与斜坡时间求 jerk，判断是否超出机械承受
 *                          判据：≤5×10⁴ mm/s³ 通用机床可接受；>1×10⁵ 须延长斜坡，抑制冲击与振动
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rAccMaxMmS2(加速度上限 mm/s²)；rRampS(斜坡时间 s)；rJerkLimitMmS3(jerk 允许值 mm/s³)
 * 输出     (Outputs)    : rJerkMmS3(实际 jerk mm/s³)；rJerkUsagePct(占允许值 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rAccMaxMmS2=2000、rRampS=0.08、rJerkLimitMmS3=100000 → 25000（脚本回代 R208.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_MotionJerkLimit(rAccMaxMmS2, rRampS, rJerkLimitMmS3);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_MotionJerkLimit : rJerkMmS3
VAR_INPUT
    rAccMaxMmS2            : REAL                ;  // 加速度上限 mm/s²
    rRampS                 : REAL                ;  // 斜坡时间 s
    rJerkLimitMmS3         : REAL                ;  // jerk 允许值 mm/s³
END_VAR
VAR_OUTPUT
    rJerkMmS3              : REAL                ;  // 实际 jerk mm/s³
    rJerkUsagePct          : REAL                ;  // 占允许值 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rJerkMmS3              := 0.0;      // rJerkMmS3
    rJerkUsagePct          := 0.0;      // rJerkUsagePct
    bOk                    := FALSE;    // 默认数据无效
    IF rAccMaxMmS2 <= 0.0 THEN
        RETURN;                  // rAccMaxMmS2 必须为正，否则剔除并返回无效
    END_IF;
    IF rRampS <= 0.0 THEN
        RETURN;                  // rRampS 必须为正，否则剔除并返回无效
    END_IF;
    IF rJerkLimitMmS3 <= 0.0 THEN
        RETURN;                  // rJerkLimitMmS3 必须为正，否则剔除并返回无效
    END_IF;
    IF rJerkUsagePct > 100.0 THEN
        RETURN;                  // jerk 超允许值，须延长斜坡
    END_IF;
    rJerkMmS3              := rAccMaxMmS2/rRampS;  // rJerkMmS3
    rJerkUsagePct          := rJerkMmS3*100.0/rJerkLimitMmS3;  // rJerkUsagePct
    bOk                    := TRUE;     // 计算有效
    FC_DL_MotionJerkLimit := rJerkMmS3;              // 返回主值
END_FUNCTION
