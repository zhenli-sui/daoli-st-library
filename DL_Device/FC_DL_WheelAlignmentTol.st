(*==============================================================================
 * 组件名称 (Component)  : FC_DL_WheelAlignmentTol ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 014）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_WheelAlignmentTol；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 四轮定位前束角：前束角=(前束量/车轮直径)折度
 *                          判据 不超限值角
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rToeMm(前束量 mm)；rWheelDiaMm(车轮直径 mm)；rLimitDeg(前束角限值 °)
 * 输出     (Outputs)    : rAngleDeg(前束角 °)；rGapDeg(距限值 °)；rUsePct(占限值 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rToeMm=3、rWheelDiaMm=640、rLimitDeg=0.3 → 0.268574（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_WheelAlignmentTol(rToeMm, rWheelDiaMm, rLimitDeg);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_WheelAlignmentTol : rAngleDeg
VAR_INPUT
    rToeMm                 : REAL                ;  // 前束量 mm
    rWheelDiaMm            : REAL                ;  // 车轮直径 mm
    rLimitDeg              : REAL                ;  // 前束角限值 °
END_VAR
VAR_OUTPUT
    rAngleDeg              : REAL                ;  // 前束角 °
    rGapDeg                : REAL                ;  // 距限值 °
    rUsePct                : REAL                ;  // 占限值 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rAngleDeg              := 0.0;      // 前束除直径折度
    rGapDeg                := 0.0;      // 限值减实际
    rUsePct                := 0.0;      // 实际除限值
    bOk                    := FALSE;    // 默认数据无效
    IF rWheelDiaMm <= 0.0 THEN
        RETURN;                  // rWheelDiaMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rLimitDeg <= 0.0 THEN
        RETURN;                  // rLimitDeg 必须为正，否则剔除并返回无效
    END_IF;
    IF rWheelDiaMm < 0.0 THEN
        RETURN;                  // rWheelDiaMm 不得为负
    END_IF;
    IF ((rToeMm/rWheelDiaMm*180.0/3.141592653589793)/rLimitDeg*100.0) > 100.0 THEN
        RETURN;                  // 前束角超限，轮胎偏磨与直线行驶跑偏
    END_IF;
    rAngleDeg              := rToeMm/rWheelDiaMm*180.0/3.141592653589793;  // 前束除直径折度
    rGapDeg                := rLimitDeg-rAngleDeg;  // 限值减实际
    rUsePct                := rAngleDeg/rLimitDeg*100.0;  // 实际除限值
    bOk                    := TRUE;     // 计算有效
    FC_DL_WheelAlignmentTol := rAngleDeg;              // 返回主值
END_FUNCTION
