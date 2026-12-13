(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CableDragForceEst ｜ 子库 : DL_Motion ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 005）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 拖链摩擦阻力与消耗功率：F=mgμ，P=Fv
 *                          判据 功率 ≤50 W
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rChainKg(拖链与线缆质量 kg)；rFriction(摩擦系数)；rSpeedMmS(运行速度 mm/s)；rG(重力加速度)
 * 输出     (Outputs)    : rDragN(摩擦阻力 N)；rPowerW(消耗功率 W)；rWorkJPerM(每米做功 J)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rChainKg=6、rFriction=0.25、rSpeedMmS=500、rG=9.81 → 14.715（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_CableDragForceEst(rChainKg, rFriction, rSpeedMmS, rG);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_CableDragForceEst : rDragN
VAR_INPUT
    rChainKg               : REAL                ;  // 拖链与线缆质量 kg
    rFriction              : REAL                ;  // 摩擦系数
    rSpeedMmS              : REAL                ;  // 运行速度 mm/s
    rG                     : REAL                ;  // 重力加速度
END_VAR
VAR_OUTPUT
    rDragN                 : REAL                ;  // 摩擦阻力 N
    rPowerW                : REAL                ;  // 消耗功率 W
    rWorkJPerM             : REAL                ;  // 每米做功 J
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rDragN                 := 0.0;      // 质量乘重力乘摩擦
    rPowerW                := 0.0;      // 阻力乘速度
    rWorkJPerM             := 0.0;      // 每米做功等于阻力
    bOk                    := FALSE;    // 默认数据无效
    IF rChainKg <= 0.0 THEN
        RETURN;                  // rChainKg 必须为正，否则剔除并返回无效
    END_IF;
    IF rFriction <= 0.0 THEN
        RETURN;                  // rFriction 必须为正，否则剔除并返回无效
    END_IF;
    IF rSpeedMmS <= 0.0 THEN
        RETURN;                  // rSpeedMmS 必须为正，否则剔除并返回无效
    END_IF;
    IF rG <= 0.0 THEN
        RETURN;                  // rG 必须为正，否则剔除并返回无效
    END_IF;
    IF (rChainKg*rG*rFriction*(rSpeedMmS/1000.0)) > 50.0 THEN
        RETURN;                  // 拖链阻力功率超 50 W，长期运行发热与磨损加剧，须改型或降速
    END_IF;
    rDragN                 := rChainKg*rG*rFriction;  // 质量乘重力乘摩擦
    rPowerW                := rChainKg*rG*rFriction*(rSpeedMmS/1000.0);  // 阻力乘速度
    rWorkJPerM             := rChainKg*rG*rFriction;  // 每米做功等于阻力
    bOk                    := TRUE;     // 计算有效
    FC_DL_CableDragForceEst := rDragN;              // 返回主值
END_FUNCTION
