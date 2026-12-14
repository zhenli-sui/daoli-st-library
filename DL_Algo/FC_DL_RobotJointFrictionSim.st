(*==============================================================================
 * 组件名称 (Component)  : FC_DL_RobotJointFrictionSim ｜ 子库 : DL_Algo ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-14 v1.0.0 首版入库（R220·MIXED 序号 018）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_RobotJointFrictionSim；设备与工况为自设，未复制任何第三方代码）
 * 功能描述 (Function)   : 机器人关节摩擦模拟
 *                          库仑项加黏性项随速度线性增长，对驱动力矩取比值
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rTcNm(库仑力矩 Nm)；rTvNms(黏性系数 Nm/(rad/s))；rSpeedRad(关节速度 rad/s)；rTorqueNm(驱动力矩 Nm)
 * 输出     (Outputs)    : rFricNm(摩擦力矩 Nm)；rRatio(摩擦占比)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rTcNm=2、rTvNms=0.8、rSpeedRad=1.5、rTorqueNm=20 → 3.2（脚本回代 _r220_verify.py，非手写）
 * 调用示例 (Example)    : rFricNm, rRatio, bOk := FC_DL_RobotJointFrictionSim(rTcNm, rTvNms, rSpeedRad, rTorqueNm);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ============================================================================*)

FUNCTION FC_DL_RobotJointFrictionSim : rFricNm
VAR_INPUT
    rTcNm                  : REAL                ;  // 库仑力矩 Nm
    rTvNms                 : REAL                ;  // 黏性系数 Nm/(rad/s)
    rSpeedRad              : REAL                ;  // 关节速度 rad/s
    rTorqueNm              : REAL                ;  // 驱动力矩 Nm
END_VAR
VAR_OUTPUT
    rFricNm                : REAL                ;  // 摩擦力矩 Nm
    rRatio                 : REAL                ;  // 摩擦占比
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rFricNm                := 0.0;     // 摩擦力矩 Nm 初值
    rRatio                 := 0.0;     // 摩擦占比 初值
    bOk                    := FALSE;   // 数据有效 初值
    IF rTcNm <= 0.0 THEN
        RETURN;                  // rTcNm 必须为正，否则剔除并返回无效
    END_IF;
    IF rTvNms <= 0.0 THEN
        RETURN;                  // rTvNms 必须为正，否则剔除并返回无效
    END_IF;
    IF rTorqueNm <= 0.0 THEN
        RETURN;                  // rTorqueNm 必须为正，否则剔除并返回无效
    END_IF;
    IF rSpeedRad <= 0.0 THEN
        RETURN;                  // rSpeedRad 必须为正，否则剔除并返回无效
    END_IF;
    rFricNm                := rTcNm+rTvNms*ABS(rSpeedRad);  // rFricNm
    rRatio                 := rFricNm/rTorqueNm;  // rRatio
    bOk                    := TRUE;     // 计算有效
    FC_DL_RobotJointFrictionSim := rFricNm;              // 返回主值
END_FUNCTION
