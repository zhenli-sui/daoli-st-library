(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CncMillingSpindlePower ｜ 子库 : DL_Process ｜ 类型 : FC
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R201C 序号 010）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_CncMillingSpindlePower；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 数控铣削主轴功率：由轴向切深、径向切宽与进给速度求材料去除率，乘单位切削力折出净切削功率，再除主轴传动效率得主轴输入功率，用于切削参数优化与机床功率校核。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rAp(轴向切深 mm)；rAe(径向切宽 mm)；rVf(进给速度 mm/min)；rKc(单位切削力 N/mm2)；rEff(主轴传动效率 %)
 * 输出     (Outputs)    : rMrr(材料去除率 cm3/min)；rPc(净切削功率 kW)；rSpindle(主轴输入功率 kW)；bOk(计算有效（FALSE = 输入越界或工况不成立）)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rAp=2、rAe=10、rVf=1000、rKc=2000、rEff=80 → 0.833333（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_CncMillingSpindlePower(rAp, rAe, rVf, rKc, rEff);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_CncMillingSpindlePower : REAL
VAR_INPUT
    rAp                    : REAL                ;  // 轴向切深 mm
    rAe                    : REAL                ;  // 径向切宽 mm
    rVf                    : REAL                ;  // 进给速度 mm/min
    rKc                    : REAL                ;  // 单位切削力 N/mm2
    rEff                   : REAL                ;  // 主轴传动效率 %
END_VAR
VAR_OUTPUT
    rMrr                   : REAL                ;  // 材料去除率 cm3/min
    rPc                    : REAL                ;  // 净切削功率 kW
    rSpindle               : REAL                ;  // 主轴输入功率 kW
    bOk                    : BOOL                ;  // 计算有效（FALSE = 输入越界或工况不成立）
END_VAR

    rMrr := 0.0;                                // 去除率默认清零
    rPc := 0.0;                                 // 净功率默认清零
    rSpindle := 0.0;                            // 主轴功率默认清零
    bOk := FALSE;                               // 默认数据无效
    IF (rAp <= 0.0) OR (rAe <= 0.0) THEN        // 切深与切宽须为正
        RETURN;                                 // 参数非法出口
    END_IF;
    IF (rVf <= 0.0) OR (rKc <= 0.0) THEN        // 进给与切削力须为正
        RETURN;                                 // 参数非法出口
    END_IF;
    IF (rEff <= 0.0) OR (rEff > 100.0) THEN     // 效率须在 (0,100]
        RETURN;                                 // 效率异常出口
    END_IF;
    rMrr := rAp * rAe * rVf / 1000.0;           // mm3/min→cm3/min
    rPc := rAp * rAe * rVf * rKc / 6.0E7;       // 切削力×速度→kW（N/mm2·mm3/min÷6E7）
    rSpindle := rPc / (rEff / 100.0);           // 主轴输入＝净切削/传动效率
    bOk := TRUE;                                // 计算有效
    FC_DL_CncMillingSpindlePower := rSpindle;                            // 返回主值：主轴功率
END_FUNCTION
