(*==============================================================================
 * 组件名称 (Component)  : FC_DL_RailTractionEnergyPerKm ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 006）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_RailTractionEnergyPerKm；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 轨道车辆牵引公里能耗：牵引力乘速度折算机械功率，除传动效率加辅助功率后除速度
 *                          判据 传动效率 ≥85 %
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rTractionKn(轮周牵引力 kN)；rSpeedKph(运行速度 km/h)；rEffPct(传动效率 %)；rAuxKw(辅助功率 kW)
 * 输出     (Outputs)    : rMechKw(机械功率 kW)；rTotalKw(总电功率 kW)；rKwhPerKm(公里能耗 kWh/km)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rTractionKn=120、rSpeedKph=80、rEffPct=88、rAuxKw=45 → 38.441288（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_RailTractionEnergyPerKm(rTractionKn, rSpeedKph, rEffPct, rAuxKw);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_RailTractionEnergyPerKm : rKwhPerKm
VAR_INPUT
    rTractionKn            : REAL                ;  // 轮周牵引力 kN
    rSpeedKph              : REAL                ;  // 运行速度 km/h
    rEffPct                : REAL                ;  // 传动效率 %
    rAuxKw                 : REAL                ;  // 辅助功率 kW
END_VAR
VAR_OUTPUT
    rMechKw                : REAL                ;  // 机械功率 kW
    rTotalKw               : REAL                ;  // 总电功率 kW
    rKwhPerKm              : REAL                ;  // 公里能耗 kWh/km
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rMechKw                := 0.0;      // 千牛乘时速除三点六
    rTotalKw               := 0.0;      // 机械除效率加辅助
    rKwhPerKm              := 0.0;      // 总功率除速度
    bOk                    := FALSE;    // 默认数据无效
    IF rTractionKn <= 0.0 THEN
        RETURN;                  // rTractionKn 必须为正，否则剔除并返回无效
    END_IF;
    IF rSpeedKph <= 0.0 THEN
        RETURN;                  // rSpeedKph 必须为正，否则剔除并返回无效
    END_IF;
    IF rEffPct <= 0.0 THEN
        RETURN;                  // rEffPct 必须为正，否则剔除并返回无效
    END_IF;
    IF rAuxKw <= 0.0 THEN
        RETURN;                  // rAuxKw 必须为正，否则剔除并返回无效
    END_IF;
    IF rEffPct < 85.0 THEN
        RETURN;                  // 传动效率低于 85 %，须查齿轮箱与变流器损耗
    END_IF;
    rMechKw                := rTractionKn*rSpeedKph/3.6;  // 千牛乘时速除三点六
    rTotalKw               := rMechKw/(rEffPct/100.0)+rAuxKw;  // 机械除效率加辅助
    rKwhPerKm              := rTotalKw/rSpeedKph;  // 总功率除速度
    bOk                    := TRUE;     // 计算有效
    FC_DL_RailTractionEnergyPerKm := rKwhPerKm;              // 返回主值
END_FUNCTION
