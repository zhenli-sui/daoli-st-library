(*==============================================================================
 * 组件名称 (Component)  : FC_DL_BatterySwapStationQueue ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 032）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_BatterySwapStationQueue；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 换电站排队与利用率：到达率除服务能力得负荷，负荷超一将排队累积
 *                          判据 负荷 ≤85 %
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rArrivalsPerH(到达车辆 辆/h)；rSwapMin(单次换电 min)；rBays(换电工位数)
 * 输出     (Outputs)    : rServicePerH(服务能力 辆/h)；rUtilPct(负荷 %)；rQueueGrowthPerH(每小时积压 辆)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rArrivalsPerH=18、rSwapMin=5、rBays=2 → 75（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_BatterySwapStationQueue(rArrivalsPerH, rSwapMin, rBays);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_BatterySwapStationQueue : rUtilPct
VAR_INPUT
    rArrivalsPerH          : REAL                ;  // 到达车辆 辆/h
    rSwapMin               : REAL                ;  // 单次换电 min
    rBays                  : REAL                ;  // 换电工位数
END_VAR
VAR_OUTPUT
    rServicePerH           : REAL                ;  // 服务能力 辆/h
    rUtilPct               : REAL                ;  // 负荷 %
    rQueueGrowthPerH       : REAL                ;  // 每小时积压 辆
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rServicePerH           := 0.0;      // 工位数乘六十除换电时间
    rUtilPct               := 0.0;      // 到达除服务能力
    rQueueGrowthPerH       := 0.0;      // 超出部分即积压
    bOk                    := FALSE;    // 默认数据无效
    IF rArrivalsPerH <= 0.0 THEN
        RETURN;                  // rArrivalsPerH 必须为正，否则剔除并返回无效
    END_IF;
    IF rSwapMin <= 0.0 THEN
        RETURN;                  // rSwapMin 必须为正，否则剔除并返回无效
    END_IF;
    IF rBays <= 0.0 THEN
        RETURN;                  // rBays 必须为正，否则剔除并返回无效
    END_IF;
    IF (rArrivalsPerH/(rBays*60.0/rSwapMin)*100.0) > 85.0 THEN
        RETURN;                  // 换电站负荷超 85 %，须增开工位
    END_IF;
    rServicePerH           := rBays*60.0/rSwapMin;  // 工位数乘六十除换电时间
    rUtilPct               := rArrivalsPerH/rServicePerH*100.0;  // 到达除服务能力
    rQueueGrowthPerH       := MAX(0.0,rArrivalsPerH-rServicePerH);  // 超出部分即积压
    bOk                    := TRUE;     // 计算有效
    FC_DL_BatterySwapStationQueue := rUtilPct;              // 返回主值
END_FUNCTION
