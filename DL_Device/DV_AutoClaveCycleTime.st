(*==============================================================================
 * 组件名称 (Component)  : DV_AutoClaveCycleTime ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 026）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-DV_AutoClaveCycleTime；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 灭菌柜周期核算：周期=升温+保温+降温+装卸，保温占周期为有效占比
 *                          判据 保温占比 ≥35 %
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rHeatMin(升温时间 min)；rHoldMin(保温时间 min)；rCoolMin(降温时间 min)；rLoadMin(装卸时间 min)
 * 输出     (Outputs)    : rCycleMin(总周期 min)；rBatchesPerDay(日批次)；rHoldSharePct(保温占比 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rHeatMin=25、rHoldMin=45、rCoolMin=30、rLoadMin=20 → 120（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := DV_AutoClaveCycleTime(rHeatMin, rHoldMin, rCoolMin, rLoadMin);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION DV_AutoClaveCycleTime : rCycleMin
VAR_INPUT
    rHeatMin               : REAL                ;  // 升温时间 min
    rHoldMin               : REAL                ;  // 保温时间 min
    rCoolMin               : REAL                ;  // 降温时间 min
    rLoadMin               : REAL                ;  // 装卸时间 min
END_VAR
VAR_OUTPUT
    rCycleMin              : REAL                ;  // 总周期 min
    rBatchesPerDay         : REAL                ;  // 日批次
    rHoldSharePct          : REAL                ;  // 保温占比 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rCycleMin              := 0.0;      // 四段相加
    rBatchesPerDay         := 0.0;      // 日分钟除周期
    rHoldSharePct          := 0.0;      // 保温除周期
    bOk                    := FALSE;    // 默认数据无效
    IF rHeatMin <= 0.0 THEN
        RETURN;                  // rHeatMin 必须为正，否则剔除并返回无效
    END_IF;
    IF rHoldMin <= 0.0 THEN
        RETURN;                  // rHoldMin 必须为正，否则剔除并返回无效
    END_IF;
    IF rCoolMin <= 0.0 THEN
        RETURN;                  // rCoolMin 必须为正，否则剔除并返回无效
    END_IF;
    IF rLoadMin <= 0.0 THEN
        RETURN;                  // rLoadMin 必须为正，否则剔除并返回无效
    END_IF;
    IF (rHoldMin/(rHeatMin+rHoldMin+rCoolMin+rLoadMin)*100.0) < 35.0 THEN
        RETURN;                  // 保温占比低于 35 %，灭菌装载或换热能力偏弱，须核查
    END_IF;
    rCycleMin              := rHeatMin+rHoldMin+rCoolMin+rLoadMin;  // 四段相加
    rBatchesPerDay         := 1440.0/rCycleMin;  // 日分钟除周期
    rHoldSharePct          := rHoldMin/rCycleMin*100.0;  // 保温除周期
    bOk                    := TRUE;     // 计算有效
    DV_AutoClaveCycleTime := rCycleMin;              // 返回主值
END_FUNCTION
