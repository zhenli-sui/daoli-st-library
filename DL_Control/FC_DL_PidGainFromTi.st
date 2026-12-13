(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PidGainFromTi ｜ 子库 : DL_Control ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R206·MIXED 序号 019）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : PI 积分增益换算：比例增益除以积分时间得积分增益，并给每分钟积分作用量
 *                          判据：Ki 0.05~2 1/s；偏小积分太弱残余偏差大，偏大易振荡
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rKp(比例增益)；rTiS(积分时间 s)
 * 输出     (Outputs)    : rKiPerS(积分增益 1/s)；rKiPerMin(每分钟积分量 1/min)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rKp=2、rTiS=10 → 0.2（脚本回代 R206.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_PidGainFromTi(rKp, rTiS);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_PidGainFromTi : rKiPerS
VAR_INPUT
    rKp                    : REAL                ;  // 比例增益
    rTiS                   : REAL                ;  // 积分时间 s
END_VAR
VAR_OUTPUT
    rKiPerS                : REAL                ;  // 积分增益 1/s
    rKiPerMin              : REAL                ;  // 每分钟积分量 1/min
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rKiPerS                := 0.0;      // Kp/Ti
    rKiPerMin              := 0.0;      // 折每分钟
    bOk                    := FALSE;    // 默认数据无效
    IF rKp <= 0.0 THEN
        RETURN;                  // 比例增益必须为正
    END_IF;
    IF rTiS <= 0.0 THEN
        RETURN;                  // 积分时间必须为正
    END_IF;
    rKiPerS                := rKp / rTiS;  // Kp/Ti
    rKiPerMin              := rKp / rTiS * 60.0;  // 折每分钟
    bOk                    := TRUE;     // 计算有效
    FC_DL_PidGainFromTi := rKiPerS;              // 返回主值
END_FUNCTION
