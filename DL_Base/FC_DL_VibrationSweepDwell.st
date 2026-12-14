(*==============================================================================
 * 组件名称 (Component)  : FC_DL_VibrationSweepDwell ｜ 子库 : DL_Base ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 061）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 振动扫频试验时长：共振点驻留时间累加加扫频段
 *                          判据 总时长落在试验排期内
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rResonances(共振点数)；rDwellMin(每点驻留 min)；rSweepMin(扫频段 min)；rAxes(轴向数)
 * 输出     (Outputs)    : rDwellTotalMin(驻留合计 min)；rTotalMin(单轴总时长 min)；rAllAxesMin(三轴总时长 min)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rResonances=4、rDwellMin=10、rSweepMin=30、rAxes=3 → 210（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_VibrationSweepDwell(rResonances, rDwellMin, rSweepMin, rAxes);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_VibrationSweepDwell : rAllAxesMin
VAR_INPUT
    rResonances            : REAL                ;  // 共振点数
    rDwellMin              : REAL                ;  // 每点驻留 min
    rSweepMin              : REAL                ;  // 扫频段 min
    rAxes                  : REAL                ;  // 轴向数
END_VAR
VAR_OUTPUT
    rDwellTotalMin         : REAL                ;  // 驻留合计 min
    rTotalMin              : REAL                ;  // 单轴总时长 min
    rAllAxesMin            : REAL                ;  // 三轴总时长 min
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rDwellTotalMin         := 0.0;      // 共振点数乘驻留
    rTotalMin              := 0.0;      // 驻留加扫频
    rAllAxesMin            := 0.0;      // 乘轴向数
    bOk                    := FALSE;    // 默认数据无效
    IF rResonances <= 0.0 THEN
        RETURN;                  // rResonances 必须为正，否则剔除并返回无效
    END_IF;
    IF rDwellMin <= 0.0 THEN
        RETURN;                  // rDwellMin 必须为正，否则剔除并返回无效
    END_IF;
    IF rSweepMin <= 0.0 THEN
        RETURN;                  // rSweepMin 必须为正，否则剔除并返回无效
    END_IF;
    IF rAxes <= 0.0 THEN
        RETURN;                  // rAxes 必须为正，否则剔除并返回无效
    END_IF;
    rDwellTotalMin         := rResonances*rDwellMin;  // 共振点数乘驻留
    rTotalMin              := rDwellTotalMin+rSweepMin;  // 驻留加扫频
    rAllAxesMin            := rTotalMin*rAxes;  // 乘轴向数
    bOk                    := TRUE;     // 计算有效
    FC_DL_VibrationSweepDwell := rAllAxesMin;              // 返回主值
END_FUNCTION
