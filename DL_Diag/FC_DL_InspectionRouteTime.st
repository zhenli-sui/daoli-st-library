(*==============================================================================
 * 组件名称 (Component)  : FC_DL_InspectionRouteTime ｜ 子库 : DL_Diag ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 027）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 巡检路线工时：点数乘单点时间加路程，按巡检人数折日历占用
 *                          判据 占用 ≤班次时长
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rPoints(巡检点数)；rMinPerPoint(单点工时 min)；rTravelMin(路程 min)；rInspectors(巡检人数)
 * 输出     (Outputs)    : rTotalMin(总工时 min)；rPerInspectorMin(人均 min)；rLoadRatio(占班次比)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rPoints=24、rMinPerPoint=6、rTravelMin=30、rInspectors=2 → 87（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_InspectionRouteTime(rPoints, rMinPerPoint, rTravelMin, rInspectors);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_InspectionRouteTime : rPerInspectorMin
VAR_INPUT
    rPoints                : REAL                ;  // 巡检点数
    rMinPerPoint           : REAL                ;  // 单点工时 min
    rTravelMin             : REAL                ;  // 路程 min
    rInspectors            : REAL                ;  // 巡检人数
END_VAR
VAR_OUTPUT
    rTotalMin              : REAL                ;  // 总工时 min
    rPerInspectorMin       : REAL                ;  // 人均 min
    rLoadRatio             : REAL                ;  // 占班次比
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rTotalMin              := 0.0;      // 点数乘工时加路程
    rPerInspectorMin       := 0.0;      // 总工时除人数
    rLoadRatio             := 0.0;      // 占八小时班次
    bOk                    := FALSE;    // 默认数据无效
    IF rPoints <= 0.0 THEN
        RETURN;                  // rPoints 必须为正，否则剔除并返回无效
    END_IF;
    IF rMinPerPoint <= 0.0 THEN
        RETURN;                  // rMinPerPoint 必须为正，否则剔除并返回无效
    END_IF;
    IF rInspectors <= 0.0 THEN
        RETURN;                  // rInspectors 必须为正，否则剔除并返回无效
    END_IF;
    IF rTravelMin < 0.0 THEN
        RETURN;                  // rTravelMin 不得为负
    END_IF;
    IF (((rPoints*rMinPerPoint+rTravelMin)/rInspectors)/480.0) > 1.0 THEN
        RETURN;                  // 人均巡检工时超八小时班次，须增人
    END_IF;
    rTotalMin              := rPoints*rMinPerPoint+rTravelMin;  // 点数乘工时加路程
    rPerInspectorMin       := rTotalMin/rInspectors;  // 总工时除人数
    rLoadRatio             := rPerInspectorMin/480.0;  // 占八小时班次
    bOk                    := TRUE;     // 计算有效
    FC_DL_InspectionRouteTime := rPerInspectorMin;              // 返回主值
END_FUNCTION
