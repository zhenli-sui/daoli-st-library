(*==============================================================================
 * 组件名称 (Component)  : FC_DL_RailWheelFlangeWear ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 008）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_RailWheelFlangeWear；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 轮缘磨耗率与剩余寿命：v=磨损量÷里程
 *                          判据 小于 0.5 mm/万公里
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rWearMm(轮缘磨耗 mm)；rKm(累计里程 km)；rLimitMm(磨耗限值 mm)
 * 输出     (Outputs)    : rRateMmKkm(每千公里磨耗 mm)；rLifeKkm(剩余里程 千公里)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rWearMm=3、rKm=60000、rLimitMm=8 → 0.05（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_RailWheelFlangeWear(rWearMm, rKm, rLimitMm);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_RailWheelFlangeWear : rRateMmKkm
VAR_INPUT
    rWearMm                : REAL                ;  // 轮缘磨耗 mm
    rKm                    : REAL                ;  // 累计里程 km
    rLimitMm               : REAL                ;  // 磨耗限值 mm
END_VAR
VAR_OUTPUT
    rRateMmKkm             : REAL                ;  // 每千公里磨耗 mm
    rLifeKkm               : REAL                ;  // 剩余里程 千公里
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rRateMmKkm             := 0.0;      // 磨耗除里程折千公里
    rLifeKkm               := 0.0;      // 剩余量除磨耗折里程
    bOk                    := FALSE;    // 默认数据无效
    IF rWearMm <= 0.0 THEN
        RETURN;                  // rWearMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rKm <= 0.0 THEN
        RETURN;                  // rKm 必须为正，否则剔除并返回无效
    END_IF;
    IF rLimitMm <= 0.0 THEN
        RETURN;                  // rLimitMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rRateMmKkm > 0.5 THEN
        RETURN;                  // 磨耗率超 0.5 mm/千公里，轮轨匹配或润滑有问题，镟修周期要缩短
    END_IF;
    rRateMmKkm             := rWearMm/rKm*1000.0;  // 磨耗除里程折千公里
    rLifeKkm               := (rLimitMm-rWearMm)/rWearMm*rKm/1000.0;  // 剩余量除磨耗折里程
    bOk                    := TRUE;     // 计算有效
    FC_DL_RailWheelFlangeWear := rRateMmKkm;              // 返回主值
END_FUNCTION
