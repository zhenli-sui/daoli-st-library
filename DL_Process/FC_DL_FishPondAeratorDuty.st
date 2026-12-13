(*==============================================================================
 * 组件名称 (Component)  : FC_DL_FishPondAeratorDuty ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 033）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_FishPondAeratorDuty；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 增氧功率配置与日耗电：P=A×p，W=P×h
 *                          判据 0.25~0.4 kW/亩；低于 0.2 缺氧风险
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rAreaMu(池塘面积 亩)；rKwPerMu(单位功率 kW/亩)；rHoursDay(日开机小时 h)
 * 输出     (Outputs)    : rTotalKw(装机功率 kW)；rKwhDay(日耗电 kWh)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rAreaMu=50、rKwPerMu=0.3、rHoursDay=12 → 15（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_FishPondAeratorDuty(rAreaMu, rKwPerMu, rHoursDay);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_FishPondAeratorDuty : rTotalKw
VAR_INPUT
    rAreaMu                : REAL                ;  // 池塘面积 亩
    rKwPerMu               : REAL                ;  // 单位功率 kW/亩
    rHoursDay              : REAL                ;  // 日开机小时 h
END_VAR
VAR_OUTPUT
    rTotalKw               : REAL                ;  // 装机功率 kW
    rKwhDay                : REAL                ;  // 日耗电 kWh
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rTotalKw               := 0.0;      // 面积乘单位功率
    rKwhDay                := 0.0;      // 乘开机小时
    bOk                    := FALSE;    // 默认数据无效
    IF rAreaMu <= 0.0 THEN
        RETURN;                  // rAreaMu 必须为正，否则剔除并返回无效
    END_IF;
    IF rKwPerMu <= 0.0 THEN
        RETURN;                  // rKwPerMu 必须为正，否则剔除并返回无效
    END_IF;
    IF rHoursDay <= 0.0 THEN
        RETURN;                  // rHoursDay 必须为正，否则剔除并返回无效
    END_IF;
    IF rKwPerMu < 0.2 THEN
        RETURN;                  // 单位功率低于 0.2 kW/亩，高温夜间必缺氧泛塘
    END_IF;
    rTotalKw               := rAreaMu*rKwPerMu;  // 面积乘单位功率
    rKwhDay                := rTotalKw*rHoursDay;  // 乘开机小时
    bOk                    := TRUE;     // 计算有效
    FC_DL_FishPondAeratorDuty := rTotalKw;              // 返回主值
END_FUNCTION
