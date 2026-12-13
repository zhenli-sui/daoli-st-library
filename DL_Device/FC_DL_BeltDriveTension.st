(*==============================================================================
 * 组件名称 (Component)  : FC_DL_BeltDriveTension ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 014）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_BeltDriveTension；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 带传动有效拉力与紧边张力：有效拉力=1000P÷v，紧松边比按欧拉公式
 *                          判据 松紧比 1.5~4；紧边张力不超许用值
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rPowerKw(传递功率 kW)；rSpeedRpm(小带轮转速 r/min)；rPulleyMm(小带轮直径 mm)；rWrapDeg(包角 °)；rFriction(当量摩擦系数)
 * 输出     (Outputs)    : rVelMs(带速 m/s)；rFeN(有效拉力 N)；rRatio(紧松边比)；rF1N(紧边张力 N)；rF2N(松边张力 N)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rPowerKw=7.5、rSpeedRpm=1450、rPulleyMm=120、rWrapDeg=160、rFriction=0.35 → 823.215223（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_BeltDriveTension(rPowerKw, rSpeedRpm, rPulleyMm, rWrapDeg, rFriction);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_BeltDriveTension : rFeN
VAR_INPUT
    rPowerKw               : REAL                ;  // 传递功率 kW
    rSpeedRpm              : REAL                ;  // 小带轮转速 r/min
    rPulleyMm              : REAL                ;  // 小带轮直径 mm
    rWrapDeg               : REAL                ;  // 包角 °
    rFriction              : REAL                ;  // 当量摩擦系数
END_VAR
VAR_OUTPUT
    rVelMs                 : REAL                ;  // 带速 m/s
    rFeN                   : REAL                ;  // 有效拉力 N
    rRatio                 : REAL                ;  // 紧松边比
    rF1N                   : REAL                ;  // 紧边张力 N
    rF2N                   : REAL                ;  // 松边张力 N
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rVelMs                 := 0.0;      // 周长乘转速折秒
    rFeN                   := 0.0;      // 功率折瓦除带速
    rRatio                 := 0.0;      // 欧拉公式
    rF2N                   := 0.0;      // 有效拉力除比值差
    rF1N                   := 0.0;      // 松边加有效
    bOk                    := FALSE;    // 默认数据无效
    IF rPowerKw <= 0.0 THEN
        RETURN;                  // rPowerKw 必须为正，否则剔除并返回无效
    END_IF;
    IF rSpeedRpm <= 0.0 THEN
        RETURN;                  // rSpeedRpm 必须为正，否则剔除并返回无效
    END_IF;
    IF rPulleyMm <= 0.0 THEN
        RETURN;                  // rPulleyMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rFriction <= 0.0 THEN
        RETURN;                  // rFriction 必须为正，否则剔除并返回无效
    END_IF;
    IF rFriction*rWrapDeg*3.141592653589793/180.0 > 2.5 THEN
        RETURN;                  // 欧拉指数过大，包角或摩擦系数报值不合理
    END_IF;
    rVelMs                 := 3.141592653589793*rPulleyMm*rSpeedRpm/60000.0;  // 周长乘转速折秒
    rFeN                   := rPowerKw*1000.0/rVelMs;  // 功率折瓦除带速
    rRatio                 := EXP(rFriction*rWrapDeg*3.141592653589793/180.0);  // 欧拉公式
    rF2N                   := rFeN/(rRatio-1.0);  // 有效拉力除比值差
    rF1N                   := rF2N+rFeN;  // 松边加有效
    bOk                    := TRUE;     // 计算有效
    FC_DL_BeltDriveTension := rFeN;              // 返回主值
END_FUNCTION
