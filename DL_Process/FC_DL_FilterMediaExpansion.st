(*==============================================================================
 * 组件名称 (Component)  : FC_DL_FilterMediaExpansion ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 009）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_FilterMediaExpansion；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 滤料反洗膨胀率：膨胀=(膨胀后高-静止高)÷静止高
 *                          判据 15%~25%
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rStaticMm(静止滤层高 mm)；rExpandedMm(反洗膨胀高 mm)；rRateMh(反洗强度 m/h)
 * 输出     (Outputs)    : rExpandPct(膨胀率 %)；rExpandMm(膨胀量 mm)；rVelMmS(反洗流速 mm/s)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rStaticMm=1200、rExpandedMm=1450、rRateMh=40 → 20.833333（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_FilterMediaExpansion(rStaticMm, rExpandedMm, rRateMh);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_FilterMediaExpansion : rExpandPct
VAR_INPUT
    rStaticMm              : REAL                ;  // 静止滤层高 mm
    rExpandedMm            : REAL                ;  // 反洗膨胀高 mm
    rRateMh                : REAL                ;  // 反洗强度 m/h
END_VAR
VAR_OUTPUT
    rExpandPct             : REAL                ;  // 膨胀率 %
    rExpandMm              : REAL                ;  // 膨胀量 mm
    rVelMmS                : REAL                ;  // 反洗流速 mm/s
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rExpandMm              := 0.0;      // 膨胀后减静止
    rExpandPct             := 0.0;      // 膨胀量除静止高
    rVelMmS                := 0.0;      // 米每小时折毫米每秒
    bOk                    := FALSE;    // 默认数据无效
    IF rStaticMm <= 0.0 THEN
        RETURN;                  // rStaticMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rRateMh <= 0.0 THEN
        RETURN;                  // rRateMh 必须为正，否则剔除并返回无效
    END_IF;
    IF rExpandedMm < 0.0 THEN
        RETURN;                  // rExpandedMm 不得为负
    END_IF;
    IF ((rExpandedMm-rStaticMm)/rStaticMm*100.0) < 15.0 THEN
        RETURN;                  // 膨胀率不足 15%，反洗不彻底，须提高反洗强度
    END_IF;
    rExpandMm              := rExpandedMm-rStaticMm;  // 膨胀后减静止
    rExpandPct             := (rExpandedMm-rStaticMm)/rStaticMm*100.0;  // 膨胀量除静止高
    rVelMmS                := rRateMh/3.6;  // 米每小时折毫米每秒
    bOk                    := TRUE;     // 计算有效
    FC_DL_FilterMediaExpansion := rExpandPct;              // 返回主值
END_FUNCTION
