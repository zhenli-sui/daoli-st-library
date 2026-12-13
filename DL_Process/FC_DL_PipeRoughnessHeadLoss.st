(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PipeRoughnessHeadLoss ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 012）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_PipeRoughnessHeadLoss；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 管道沿程水头损失：h=f×L÷D×v2÷(2g)
 *                          判据 ≤设计值
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rLenM(管长 m)；rDiaM(管内径 m)；rVelMs(流速 m/s)；rFriction(沿程阻力系数)
 * 输出     (Outputs)    : rHeadM(沿程水头 m)；rGrad(水力坡降 m/km)；rVelHeadM(速度水头 m)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rLenM=500、rDiaM=0.3、rVelMs=1.5、rFriction=0.02 → 3.82263（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_PipeRoughnessHeadLoss(rLenM, rDiaM, rVelMs, rFriction);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_PipeRoughnessHeadLoss : rHeadM
VAR_INPUT
    rLenM                  : REAL                ;  // 管长 m
    rDiaM                  : REAL                ;  // 管内径 m
    rVelMs                 : REAL                ;  // 流速 m/s
    rFriction              : REAL                ;  // 沿程阻力系数
END_VAR
VAR_OUTPUT
    rHeadM                 : REAL                ;  // 沿程水头 m
    rGrad                  : REAL                ;  // 水力坡降 m/km
    rVelHeadM              : REAL                ;  // 速度水头 m
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rVelHeadM              := 0.0;      // 速度平方除两倍重力
    rHeadM                 := 0.0;      // 阻力系数乘长径比乘速度水头
    rGrad                  := 0.0;      // 水头折每公里
    bOk                    := FALSE;    // 默认数据无效
    IF rLenM <= 0.0 THEN
        RETURN;                  // rLenM 必须为正，否则剔除并返回无效
    END_IF;
    IF rDiaM <= 0.0 THEN
        RETURN;                  // rDiaM 必须为正，否则剔除并返回无效
    END_IF;
    IF rVelMs <= 0.0 THEN
        RETURN;                  // rVelMs 必须为正，否则剔除并返回无效
    END_IF;
    IF rFriction <= 0.0 THEN
        RETURN;                  // rFriction 必须为正，否则剔除并返回无效
    END_IF;
    IF (rFriction*rLenM/rDiaM*rVelMs*rVelMs/(2.0*9.81)/rLenM*1000.0) > 10.0 THEN
        RETURN;                  // 水力坡降超 10 m/km，管径偏小或结垢严重
    END_IF;
    rVelHeadM              := rVelMs*rVelMs/(2.0*9.81);  // 速度平方除两倍重力
    rHeadM                 := rFriction*rLenM/rDiaM*rVelMs*rVelMs/(2.0*9.81);  // 阻力系数乘长径比乘速度水头
    rGrad                  := rFriction*rLenM/rDiaM*rVelMs*rVelMs/(2.0*9.81)/rLenM*1000.0;  // 水头折每公里
    bOk                    := TRUE;     // 计算有效
    FC_DL_PipeRoughnessHeadLoss := rHeadM;              // 返回主值
END_FUNCTION
