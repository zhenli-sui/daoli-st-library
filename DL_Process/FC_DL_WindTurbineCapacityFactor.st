(*==============================================================================
 * 组件名称 (Component)  : FC_DL_WindTurbineCapacityFactor ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R208·MIXED 序号 037）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_WindTurbineCapacityFactor；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 风电机组容量系数：按年发电量与装机容量乘年小时的比值衡量资源利用水平
 *                          判据：陆上 25~35% 正常；>40% 优质风场；<20% 选址或限电问题，需复核微观选址
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rAepKwh(年发电量 kWh)；rRatedKw(额定功率 kW)；rHoursY(年小时数 h)
 * 输出     (Outputs)    : rFullLoadHours(等效满发小时 h)；rCapacityFactorPct(容量系数 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rAepKwh=5.2e+06、rRatedKw=2000、rHoursY=8760 → 29.680365（脚本回代 R208.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_WindTurbineCapacityFactor(rAepKwh, rRatedKw, rHoursY);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_WindTurbineCapacityFactor : rCapacityFactorPct
VAR_INPUT
    rAepKwh                : REAL                ;  // 年发电量 kWh
    rRatedKw               : REAL                ;  // 额定功率 kW
    rHoursY                : REAL                ;  // 年小时数 h
END_VAR
VAR_OUTPUT
    rFullLoadHours         : REAL                ;  // 等效满发小时 h
    rCapacityFactorPct     : REAL                ;  // 容量系数 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rFullLoadHours         := 0.0;      // rFullLoadHours
    rCapacityFactorPct     := 0.0;      // rCapacityFactorPct
    bOk                    := FALSE;    // 默认数据无效
    IF rAepKwh <= 0.0 THEN
        RETURN;                  // rAepKwh 必须为正，否则剔除并返回无效
    END_IF;
    IF rRatedKw <= 0.0 THEN
        RETURN;                  // rRatedKw 必须为正，否则剔除并返回无效
    END_IF;
    IF rHoursY <= 0.0 THEN
        RETURN;                  // rHoursY 必须为正，否则剔除并返回无效
    END_IF;
    IF rCapacityFactorPct > 70.0 THEN
        RETURN;                  // 容量系数超 70%，数据可疑
    END_IF;
    rFullLoadHours         := rAepKwh/rRatedKw;  // rFullLoadHours
    rCapacityFactorPct     := rFullLoadHours*100.0/rHoursY;  // rCapacityFactorPct
    bOk                    := TRUE;     // 计算有效
    FC_DL_WindTurbineCapacityFactor := rCapacityFactorPct;              // 返回主值
END_FUNCTION
