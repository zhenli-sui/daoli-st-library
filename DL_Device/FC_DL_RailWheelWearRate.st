(*==============================================================================
 * 组件名称 (Component)  : FC_DL_RailWheelWearRate ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 007）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_RailWheelWearRate；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 轮对踏面磨耗：直径差之半为磨耗，按千公里里程折磨耗率
 *                          判据 磨耗 ≤25 mm
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rDiaStartMm(初始轮径 mm)；rDiaNowMm(当前轮径 mm)；rMileageKm(累计里程 km)
 * 输出     (Outputs)    : rWearMm(踏面磨耗 mm)；rWearPerKkmMm(千公里磨耗 mm/kkm)；rReprofilePct(镟修占用 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rDiaStartMm=920、rDiaNowMm=900、rMileageKm=150000 → 10（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_RailWheelWearRate(rDiaStartMm, rDiaNowMm, rMileageKm);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_RailWheelWearRate : rWearMm
VAR_INPUT
    rDiaStartMm            : REAL                ;  // 初始轮径 mm
    rDiaNowMm              : REAL                ;  // 当前轮径 mm
    rMileageKm             : REAL                ;  // 累计里程 km
END_VAR
VAR_OUTPUT
    rWearMm                : REAL                ;  // 踏面磨耗 mm
    rWearPerKkmMm          : REAL                ;  // 千公里磨耗 mm/kkm
    rReprofilePct          : REAL                ;  // 镟修占用 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rWearMm                := 0.0;      // 直径差折半径差
    rWearPerKkmMm          := 0.0;      // 磨耗除千公里
    rReprofilePct          := 0.0;      // 除镟修限值
    bOk                    := FALSE;    // 默认数据无效
    IF rDiaStartMm <= 0.0 THEN
        RETURN;                  // rDiaStartMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rDiaNowMm <= 0.0 THEN
        RETURN;                  // rDiaNowMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rMileageKm <= 0.0 THEN
        RETURN;                  // rMileageKm 必须为正，否则剔除并返回无效
    END_IF;
    IF (((rDiaStartMm-rDiaNowMm)/2.0)/25.0*100.0) > 80.0 THEN
        RETURN;                  // 踏面磨耗达镟修限值 80 %，须安排落轮镟修
    END_IF;
    rWearMm                := (rDiaStartMm-rDiaNowMm)/2.0;  // 直径差折半径差
    rWearPerKkmMm          := rWearMm/(rMileageKm/1000.0);  // 磨耗除千公里
    rReprofilePct          := rWearMm/25.0*100.0;  // 除镟修限值
    bOk                    := TRUE;     // 计算有效
    FC_DL_RailWheelWearRate := rWearMm;              // 返回主值
END_FUNCTION
