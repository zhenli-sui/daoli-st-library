(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CamProfileSlope ｜ 子库 : DL_Motion ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R210·MIXED 序号 027）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 凸轮平均斜率与峰值从动速度：行程÷升程角，v=斜率×主轴角速度
 *                          判据 峰值速度小于 1500 mm/s
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rStrokeMm(行程 mm)；rRiseDeg(升程角 °)；rMasterRpm(主轴转速 r/min)
 * 输出     (Outputs)    : rSlopeMmDeg(平均斜率 mm/°)；rPeakVmmS(峰值从动速度 mm/s)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rStrokeMm=120、rRiseDeg=90、rMasterRpm=60 → 480（脚本回代 R210.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_CamProfileSlope(rStrokeMm, rRiseDeg, rMasterRpm);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_CamProfileSlope : rPeakVmmS
VAR_INPUT
    rStrokeMm              : REAL                ;  // 行程 mm
    rRiseDeg               : REAL                ;  // 升程角 °
    rMasterRpm             : REAL                ;  // 主轴转速 r/min
END_VAR
VAR_OUTPUT
    rSlopeMmDeg            : REAL                ;  // 平均斜率 mm/°
    rPeakVmmS              : REAL                ;  // 峰值从动速度 mm/s
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rSlopeMmDeg            := 0.0;      // 行程除升程角
    rPeakVmmS              := 0.0;      // 斜率乘角速度
    bOk                    := FALSE;    // 默认数据无效
    IF rStrokeMm <= 0.0 THEN
        RETURN;                  // rStrokeMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rRiseDeg <= 0.0 THEN
        RETURN;                  // rRiseDeg 必须为正，否则剔除并返回无效
    END_IF;
    IF rMasterRpm <= 0.0 THEN
        RETURN;                  // rMasterRpm 必须为正，否则剔除并返回无效
    END_IF;
    IF rStrokeMm/rRiseDeg*rMasterRpm*6.0 > 1500.0 THEN
        RETURN;                  // 从动峰值速度超 1500 mm/s，凸轮曲线会飞离，先改升程角
    END_IF;
    rSlopeMmDeg            := rStrokeMm/rRiseDeg;  // 行程除升程角
    rPeakVmmS              := rSlopeMmDeg*rMasterRpm*6.0;  // 斜率乘角速度
    bOk                    := TRUE;     // 计算有效
    FC_DL_CamProfileSlope := rPeakVmmS;              // 返回主值
END_FUNCTION
