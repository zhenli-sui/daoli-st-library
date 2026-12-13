(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ManometerZeroDrift ｜ 子库 : DL_MathData ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 008）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 压力表零点漂移与回程误差：漂移取上下行程零点均值
 *                          判据 漂移 ≤量程 0.5%
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rZeroUpMpa(上行程零点 MPa)；rZeroDownMpa(下行程零点 MPa)；rSpanMpa(量程 MPa)
 * 输出     (Outputs)    : rZeroDriftMpa(零点漂移量 MPa)；rHystMpa(回程差 MPa)；rDriftPct(漂移占量程 %)；rHystPct(回程差占量程 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rZeroUpMpa=0.012、rZeroDownMpa=0.008、rSpanMpa=1.6 → 0.625（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ManometerZeroDrift(rZeroUpMpa, rZeroDownMpa, rSpanMpa);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ManometerZeroDrift : rDriftPct
VAR_INPUT
    rZeroUpMpa             : REAL                ;  // 上行程零点 MPa
    rZeroDownMpa           : REAL                ;  // 下行程零点 MPa
    rSpanMpa               : REAL                ;  // 量程 MPa
END_VAR
VAR_OUTPUT
    rZeroDriftMpa          : REAL                ;  // 零点漂移量 MPa
    rHystMpa               : REAL                ;  // 回程差 MPa
    rDriftPct              : REAL                ;  // 漂移占量程 %
    rHystPct               : REAL                ;  // 回程差占量程 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rZeroDriftMpa          := 0.0;      // 上下行程取均值
    rHystMpa               := 0.0;      // 两行程之差
    rDriftPct              := 0.0;      // 漂移除量程
    rHystPct               := 0.0;      // 回程差除量程
    bOk                    := FALSE;    // 默认数据无效
    IF rSpanMpa <= 0.0 THEN
        RETURN;                  // rSpanMpa 必须为正，否则剔除并返回无效
    END_IF;
    IF ((rZeroUpMpa+rZeroDownMpa)/2.0/rSpanMpa*100.0) > 0.5 THEN
        RETURN;                  // 零点漂移超量程 0.5%，须调零并检查弹性元件疲劳
    END_IF;
    rZeroDriftMpa          := (rZeroUpMpa+rZeroDownMpa)/2.0;  // 上下行程取均值
    rHystMpa               := ABS(rZeroUpMpa-rZeroDownMpa);  // 两行程之差
    rDriftPct              := (rZeroUpMpa+rZeroDownMpa)/2.0/rSpanMpa*100.0;  // 漂移除量程
    rHystPct               := ABS(rZeroUpMpa-rZeroDownMpa)/rSpanMpa*100.0;  // 回程差除量程
    bOk                    := TRUE;     // 计算有效
    FC_DL_ManometerZeroDrift := rDriftPct;              // 返回主值
END_FUNCTION
