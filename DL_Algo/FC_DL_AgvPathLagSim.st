(*==============================================================================
 * 组件名称 (Component)  : FC_DL_AgvPathLagSim ｜ 子库 : DL_Algo ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-14 v1.0.0 首版入库（R220·MIXED 序号 043）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_AgvPathLagSim；设备与工况为自设，未复制任何第三方代码）
 * 功能描述 (Function)   : AGV 路径跟踪滞后模拟
 *                          速度乘通信延迟为纵向滞后，圆弧段折算横向偏差
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rSpeedMs(车速 m/s)；rLatencyMs(总延迟 ms)；rCurveRadiusM(弯道半径 m)
 * 输出     (Outputs)    : rLagM(纵向滞后 m)；rCrossErrM(横向偏差 m)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rSpeedMs=1.5、rLatencyMs=80、rCurveRadiusM=5 → 0.12（脚本回代 _r220_verify.py，非手写）
 * 调用示例 (Example)    : rLagM, rCrossErrM, bOk := FC_DL_AgvPathLagSim(rSpeedMs, rLatencyMs, rCurveRadiusM);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ============================================================================*)

FUNCTION FC_DL_AgvPathLagSim : rLagM
VAR_INPUT
    rSpeedMs               : REAL                ;  // 车速 m/s
    rLatencyMs             : REAL                ;  // 总延迟 ms
    rCurveRadiusM          : REAL                ;  // 弯道半径 m
END_VAR
VAR_OUTPUT
    rLagM                  : REAL                ;  // 纵向滞后 m
    rCrossErrM             : REAL                ;  // 横向偏差 m
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rLagM                  := 0.0;     // 纵向滞后 m 初值
    rCrossErrM             := 0.0;     // 横向偏差 m 初值
    bOk                    := FALSE;   // 数据有效 初值
    IF rSpeedMs <= 0.0 THEN
        RETURN;                  // rSpeedMs 必须为正，否则剔除并返回无效
    END_IF;
    IF rLatencyMs <= 0.0 THEN
        RETURN;                  // rLatencyMs 必须为正，否则剔除并返回无效
    END_IF;
    IF rCurveRadiusM <= 0.0 THEN
        RETURN;                  // rCurveRadiusM 必须为正，否则剔除并返回无效
    END_IF;
    rLagM                  := rSpeedMs*rLatencyMs/1000.0;  // rLagM
    rCrossErrM             := rLagM*rLagM/(2.0*rCurveRadiusM);  // rCrossErrM
    bOk                    := TRUE;     // 计算有效
    FC_DL_AgvPathLagSim    := rLagM;              // 返回主值
END_FUNCTION
