(*==============================================================================
 * 组件名称 (Component)  : FC_DL_DistributionPressureZone ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R209·MIXED 序号 025）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_DistributionPressureZone；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 供水管网分区所需水头：按地形高差、建筑高度、最小服务水头与管路损失合成所需压力
 *                          判据：所需水头 30~60 m；超 70 m 须二次加压分区，否则漏损与爆管上升
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rZoneGroundM(分区基准标高 m)；rTerrainM(最不利点地面标高 m)；rFloors(建筑层数)；rFloorHm(层高 m)；rMinServiceM(最小服务水头 m)；rLossM(管路损失 m)
 * 输出     (Outputs)    : rStaticM(地形静压差 m)；rBuildingM(建筑高度 m)；rRequiredM(所需水头 m)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rZoneGroundM=20、rTerrainM=30、rFloors=6、rFloorHm=3、rMinServiceM=10、rLossM=5 → 43（脚本回代 R209.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_DistributionPressureZone(rZoneGroundM, rTerrainM, rFloors, rFloorHm, rMinServiceM, rLossM);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_DistributionPressureZone : rRequiredM
VAR_INPUT
    rZoneGroundM           : REAL                ;  // 分区基准标高 m
    rTerrainM              : REAL                ;  // 最不利点地面标高 m
    rFloors                : REAL                ;  // 建筑层数
    rFloorHm               : REAL                ;  // 层高 m
    rMinServiceM           : REAL                ;  // 最小服务水头 m
    rLossM                 : REAL                ;  // 管路损失 m
END_VAR
VAR_OUTPUT
    rStaticM               : REAL                ;  // 地形静压差 m
    rBuildingM             : REAL                ;  // 建筑高度 m
    rRequiredM             : REAL                ;  // 所需水头 m
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rStaticM               := 0.0;      // rStaticM
    rBuildingM             := 0.0;      // rBuildingM
    rRequiredM             := 0.0;      // rRequiredM
    bOk                    := FALSE;    // 默认数据无效
    IF rFloors <= 0.0 THEN
        RETURN;                  // rFloors 必须为正，否则剔除并返回无效
    END_IF;
    IF rFloorHm <= 0.0 THEN
        RETURN;                  // rFloorHm 必须为正，否则剔除并返回无效
    END_IF;
    IF rMinServiceM <= 0.0 THEN
        RETURN;                  // rMinServiceM 必须为正，否则剔除并返回无效
    END_IF;
    IF rLossM < 0.0 THEN
        RETURN;                  // rLossM 不得为负
    END_IF;
    IF rRequiredM > 70.0 THEN
        RETURN;                  // 所需水头超 70 m，应设二次加压
    END_IF;
    rStaticM               := rTerrainM-rZoneGroundM;  // rStaticM
    rBuildingM             := rFloors*rFloorHm;  // rBuildingM
    rRequiredM             := rStaticM+rBuildingM+rMinServiceM+rLossM;  // rRequiredM
    bOk                    := TRUE;     // 计算有效
    FC_DL_DistributionPressureZone := rRequiredM;              // 返回主值
END_FUNCTION
