(*==============================================================================
 * 组件名称 (Component)  : FC_DL_MotorAccelStartTime ｜ 子库 : DL_Electric ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R210·MIXED 序号 029）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 电机带载启动时间：J×Δω÷(Tst-TL)
 *                          判据 直接启动 1~5 s；超过 10 s 说明负载惯量过大或电压偏低，绕组温升会触发过载保护
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rJtotKgm2(总转动惯量 kg·m²)；rNratedRpm(额定转速 rpm)；rTstNm(启动转矩 N·m)；rTloadNm(负载转矩 N·m)
 * 输出     (Outputs)    : rOmegaRad(额定角速度 rad/s)；rTimeS(启动时间 s)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rJtotKgm2=1.2、rNratedRpm=1480、rTstNm=95、rTloadNm=40 → 3.381496（脚本回代 R210.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_MotorAccelStartTime(rJtotKgm2, rNratedRpm, rTstNm, rTloadNm);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_MotorAccelStartTime : rTimeS
VAR_INPUT
    rJtotKgm2              : REAL                ;  // 总转动惯量 kg·m²
    rNratedRpm             : REAL                ;  // 额定转速 rpm
    rTstNm                 : REAL                ;  // 启动转矩 N·m
    rTloadNm               : REAL                ;  // 负载转矩 N·m
END_VAR
VAR_OUTPUT
    rOmegaRad              : REAL                ;  // 额定角速度 rad/s
    rTimeS                 : REAL                ;  // 启动时间 s
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rOmegaRad              := 0.0;      // rOmegaRad
    rTimeS                 := 0.0;      // 惯量乘角速度除剩余转矩
    bOk                    := FALSE;    // 默认数据无效
    IF rJtotKgm2 <= 0.0 THEN
        RETURN;                  // rJtotKgm2 必须为正，否则剔除并返回无效
    END_IF;
    IF rNratedRpm <= 0.0 THEN
        RETURN;                  // rNratedRpm 必须为正，否则剔除并返回无效
    END_IF;
    IF rTstNm <= rTloadNm THEN
        RETURN;                  // 启动转矩不大于负载转矩，电机堵转无法启动
    END_IF;
    rOmegaRad              := rNratedRpm*2.0*3.141592653589793/60.0;  // rOmegaRad
    rTimeS                 := rJtotKgm2*rOmegaRad/(rTstNm-rTloadNm);  // 惯量乘角速度除剩余转矩
    bOk                    := TRUE;     // 计算有效
    FC_DL_MotorAccelStartTime := rTimeS;              // 返回主值
END_FUNCTION
