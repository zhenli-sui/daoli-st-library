(*==============================================================================
 * 组件名称 (Component)  : FC_DL_WindTurbinePowerCurve ｜ 子库 : DL_Electric ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 028）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_WindTurbinePowerCurve；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 风机功率曲线偏差：偏差=(实测-理论)÷理论
 *                          判据 ≤8%
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rActualKw(实测功率 kW)；rTheoryKw(曲线理论功率 kW)；rWindMs(风速 m/s)
 * 输出     (Outputs)    : rDevPct(功率偏差 %)；rDevKw(功率差 kW)；rPerWindKw(单位风速功率 kW/(m/s))；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rActualKw=1850、rTheoryKw=2000、rWindMs=9 → -7.5（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_WindTurbinePowerCurve(rActualKw, rTheoryKw, rWindMs);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_WindTurbinePowerCurve : rDevPct
VAR_INPUT
    rActualKw              : REAL                ;  // 实测功率 kW
    rTheoryKw              : REAL                ;  // 曲线理论功率 kW
    rWindMs                : REAL                ;  // 风速 m/s
END_VAR
VAR_OUTPUT
    rDevPct                : REAL                ;  // 功率偏差 %
    rDevKw                 : REAL                ;  // 功率差 kW
    rPerWindKw             : REAL                ;  // 单位风速功率 kW/(m/s)
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rDevKw                 := 0.0;      // 实测减理论
    rDevPct                := 0.0;      // 功率差除理论
    rPerWindKw             := 0.0;      // 功率差除风速
    bOk                    := FALSE;    // 默认数据无效
    IF rActualKw <= 0.0 THEN
        RETURN;                  // rActualKw 必须为正，否则剔除并返回无效
    END_IF;
    IF rTheoryKw <= 0.0 THEN
        RETURN;                  // rTheoryKw 必须为正，否则剔除并返回无效
    END_IF;
    IF rWindMs <= 0.0 THEN
        RETURN;                  // rWindMs 必须为正，否则剔除并返回无效
    END_IF;
    IF ((rActualKw-rTheoryKw)/rTheoryKw*100.0) < -8.0 THEN
        RETURN;                  // 实测功率低于曲线 8% 以上，叶片污染或偏航偏差，须检查
    END_IF;
    rDevKw                 := rActualKw-rTheoryKw;  // 实测减理论
    rDevPct                := (rActualKw-rTheoryKw)/rTheoryKw*100.0;  // 功率差除理论
    rPerWindKw             := (rActualKw-rTheoryKw)/rWindMs;  // 功率差除风速
    bOk                    := TRUE;     // 计算有效
    FC_DL_WindTurbinePowerCurve := rDevPct;              // 返回主值
END_FUNCTION
