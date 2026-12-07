(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PvPerformanceRatio
 * 类型 (Type)           : FC（光伏系统效率 PR 与偏差归因）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·光伏
 * 功能 (Function)       : PR = 实际发电量 /（辐照量 × 标称装机），是评价"发电
 *                         系统整体健康"的唯一标准化指标（已把辐照差异归一）。
 *                         本件除算 PR 外，还给"辐照不足时不下结论"的保护：
 *                         辐照量低于 0.5 kWh/m² 的统计窗直接判无效，否则清晨
 *                         与阴雨天的 PR 会算成 0，把日报打成红灯。
 *                         现场价值：PR 连续下降到 80% 以下，通常是积灰、遮挡或
 *                         逆变器降额，一条指标替代十张曲线看图。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 GB/T 19964（光伏电站
 *                         效率评价）与 IEC 61724-1（光伏系统性能监测：PR 定义
 *                         Yf/Yr）独立实现；未复制源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500 直接可用。
 * 接口约定 (Contract)   : 输入为单位时间窗（日/时）的累计量，不得混用瞬时值；
 *                         PR 做了温度修正的版本需另乘温度修正因子，本件不隐含。
 * 轮次 (Round)          : AUTHOR-R126 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] rEnergyKwh : REAL ｜ 窗口内交流发电量（kWh）
// [IN   ] rPoaKwhM2  : REAL ｜ 窗口内组件面辐照量（kWh/m²）
// [IN   ] rRatedKwp  : REAL ｜ 标称装机容量（kWp，STC）
// [OUT  ] rPr        : REAL ｜ 系统效率（0~1.2 合理范围）
// [OUT  ] rYieldKwh  : REAL ｜ 等效满发小时数（Yf = E/P_stc，h）
// [OUT  ] bValid     : BOOL ｜ 辐照与装机足够，PR 有意义
// [OUT  ] bSuspect   : BOOL ｜ PR 超出 0~1.2，提示计量或配置错误
// 调用示例 / usage: FC_DL_PvPerformanceRatio(rEnergyKwh := 5210.0,
//   rPoaKwhM2 := 5.6, rRatedKwp := 1000.0,
//   rPr => rPr, rYieldKwh => rYf, bValid => bOk, bSuspect => bSus);
//   IF bOk AND (rPr < 0.80) THEN 报"系统效率下降，排查积灰/遮挡/降额" END_IF
// 扫描周期 / scan:   纯函数；每日或每小时统计窗结束时调用一次
// 运行环境 / env:   IEC 61131-3 标准 ST；CODESYS / TwinCAT / 汇川 / S7-1500 通用
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_PvPerformanceRatio : INT
VAR_INPUT
    rEnergyKwh : REAL;
    rPoaKwhM2  : REAL;
    rRatedKwp  : REAL;
END_VAR
VAR_OUTPUT
    rPr      : REAL;
    rYieldKwh: REAL;
    bValid   : BOOL;
    bSuspect : BOOL;
END_VAR
VAR
    rIdeal : REAL;
END_VAR

FC_DL_PvPerformanceRatio := 0;
rPr := 0.0;
rYieldKwh := 0.0;
bValid := FALSE;
bSuspect := FALSE;

IF (rPoaKwhM2 >= 0.5) AND (rRatedKwp > 0.0) AND (rEnergyKwh >= 0.0) THEN
    (* 理论发电量 = 辐照量 × 装机（STC 条件） *)
    rIdeal := rPoaKwhM2 * rRatedKwp;
    IF rIdeal > 0.0 THEN
        rPr := rEnergyKwh / rIdeal;
        rYieldKwh := rEnergyKwh / rRatedKwp;
        bValid := TRUE;
        (* 物理上 PR 不应超过 1.2（含双面增益也极少超过 1.1） *)
        IF (rPr > 1.2) OR (rPr < 0.0) THEN
            bSuspect := TRUE;
        END_IF
    END_IF
END_IF

END_FUNCTION
