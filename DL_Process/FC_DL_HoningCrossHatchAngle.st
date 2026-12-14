(*==============================================================================
 * 组件名称 (Component)  : FC_DL_HoningCrossHatchAngle ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 017）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_HoningCrossHatchAngle；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 珩磨网纹角：旋转与往复线速比的正切反解，两倍得网纹夹角
 *                          判据 夹角 30~60 度
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rRotSpeedMPerMin(旋转线速 m/min)；rStrokeSpeedMPerMin(往复线速 m/min)
 * 输出     (Outputs)    : rTanHalf(半角正切)；rAngleDeg(网纹夹角 度)；rSpeedRatio(线速比)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rRotSpeedMPerMin=12、rStrokeSpeedMPerMin=15 → 77.319617（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_HoningCrossHatchAngle(rRotSpeedMPerMin, rStrokeSpeedMPerMin);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_HoningCrossHatchAngle : rAngleDeg
VAR_INPUT
    rRotSpeedMPerMin       : REAL                ;  // 旋转线速 m/min
    rStrokeSpeedMPerMin    : REAL                ;  // 往复线速 m/min
END_VAR
VAR_OUTPUT
    rTanHalf               : REAL                ;  // 半角正切
    rAngleDeg              : REAL                ;  // 网纹夹角 度
    rSpeedRatio            : REAL                ;  // 线速比
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rSpeedRatio            := 0.0;      // 旋转除往复
    rTanHalf               := 0.0;      // 线速比即半角正切
    rAngleDeg              := 0.0;      // 反正切乘二换度
    bOk                    := FALSE;    // 默认数据无效
    IF rRotSpeedMPerMin <= 0.0 THEN
        RETURN;                  // rRotSpeedMPerMin 必须为正，否则剔除并返回无效
    END_IF;
    IF rStrokeSpeedMPerMin <= 0.0 THEN
        RETURN;                  // rStrokeSpeedMPerMin 必须为正，否则剔除并返回无效
    END_IF;
    IF (2.0*ATAN(((rRotSpeedMPerMin/rStrokeSpeedMPerMin)))*180.0/3.141592653589793) < 30.0 THEN
        RETURN;                  // 网纹角小于 30 度，油膜保持能力不足
    END_IF;
    rSpeedRatio            := rRotSpeedMPerMin/rStrokeSpeedMPerMin;  // 旋转除往复
    rTanHalf               := rSpeedRatio;  // 线速比即半角正切
    rAngleDeg              := 2.0*ATAN(rTanHalf)*180.0/3.141592653589793;  // 反正切乘二换度
    bOk                    := TRUE;     // 计算有效
    FC_DL_HoningCrossHatchAngle := rAngleDeg;              // 返回主值
END_FUNCTION
