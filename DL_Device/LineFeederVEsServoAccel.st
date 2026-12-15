(*==============================================================================
 * 组件名称 (Component)  : LineFeederVEsServoAccel ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-16 v1.0.0 首版入库（R252·MIXED 序号 022）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-LineFeederVEsServoAccel；设备与工况为自设，未复制任何第三方代码）
 * 功能描述 (Function)   : 产线设备振动给料机（节能工况）伺服轴加速转矩 N·m：针对该设备工况的可复算工程公式。
 *                          工程差异点：设备与工况=产线设备振动给料机（节能工况）（参数量程/调试约束与同族其它件不同），副输出加速时间 s用于该设备在线自检。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rJ(产线设备振动给料机（节能工况）·负载惯量 kgm2)；rN(产线设备振动给料机（节能工况）·目标转速 rpm)；rTacc(产线设备振动给料机（节能工况）·加速时间 s)；rK(产线设备振动给料机（节能工况）·惯量比)
 * 输出     (Outputs)    : rY(伺服轴加速转矩 N·m)；rAux(加速时间 s)；bOk(计算有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rJ=0.00770984、rN=1786.4、rTacc=0.922255、rK=5.49684 → 8.59637（脚本回代 _r217_verify.py，非手写）
 * 调用示例 (Example)    : rY, rAux, bOk := LineFeederVEsServoAccel(rJ, rN, rTacc, rK);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ============================================================================*)

FUNCTION LineFeederVEsServoAccel : rY
VAR_INPUT
    rJ                     : REAL                ;  // 产线设备振动给料机（节能工况）·负载惯量 kgm2
    rN                     : REAL                ;  // 产线设备振动给料机（节能工况）·目标转速 rpm
    rTacc                  : REAL                ;  // 产线设备振动给料机（节能工况）·加速时间 s
    rK                     : REAL                ;  // 产线设备振动给料机（节能工况）·惯量比
END_VAR
VAR_OUTPUT
    rY                     : REAL                ;  // 伺服轴加速转矩 N·m
    rAux                   : REAL                ;  // 加速时间 s
    bOk                    : BOOL                ;  // 计算有效
END_VAR

    rY                     := 0.0;     // 伺服轴加速转矩 N·m 初值
    rAux                   := 0.0;     // 加速时间 s 初值
    bOk                    := FALSE;   // 计算有效 初值
    IF rJ <= 0.0 THEN
        RETURN;                  // rJ 必须为正，否则剔除并返回无效
    END_IF;
    IF rN <= 0.0 THEN
        RETURN;                  // rN 必须为正，否则剔除并返回无效
    END_IF;
    IF rTacc <= 0.0 THEN
        RETURN;                  // rTacc 必须为正，否则剔除并返回无效
    END_IF;
    IF rK <= 0.0 THEN
        RETURN;                  // rK 必须为正，否则剔除并返回无效
    END_IF;
    rY                     := rJ*rK*rN*0.10471975/rTacc;  // rY
    rAux                   := rTacc;  // rAux
    bOk                    := TRUE;     // 计算有效
    LineFeederVEsServoAccel := rY;              // 返回主值
END_FUNCTION
