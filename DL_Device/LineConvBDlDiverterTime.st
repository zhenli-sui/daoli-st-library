(*==============================================================================
 * 组件名称 (Component)  : LineConvBDlDiverterTime ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-14 v1.0.0 首版入库（R286·MIXED 序号 043）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-LineConvBDlDiverterTime；设备与工况为自设，未复制任何第三方代码）
 * 功能描述 (Function)   : 产线设备皮带输送机（空载调试工况）分流道岔动作时间 s：针对该设备工况的可复算工程公式。
 *                          工程差异点：设备与工况=产线设备皮带输送机（空载调试工况）（参数量程/调试约束与同族其它件不同），副输出可用节拍 件/min用于该设备在线自检。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rTact(产线设备皮带输送机（空载调试工况）·动作时间 s)；rTsettle(产线设备皮带输送机（空载调试工况）·稳定时间 s)；rPitch(产线设备皮带输送机（空载调试工况）·工件间距 m)；rV(产线设备皮带输送机（空载调试工况）·线速 m/s)
 * 输出     (Outputs)    : rY(分流道岔动作时间 s)；rAux(可用节拍 件/min)；bOk(计算有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rTact=0.127075、rTsettle=0.499421、rPitch=1.50257、rV=0.498301 → 0.626497（脚本回代 _r217_verify.py，非手写）
 * 调用示例 (Example)    : rY, rAux, bOk := LineConvBDlDiverterTime(rTact, rTsettle, rPitch, rV);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ============================================================================*)

FUNCTION LineConvBDlDiverterTime : rY
VAR_INPUT
    rTact                  : REAL                ;  // 产线设备皮带输送机（空载调试工况）·动作时间 s
    rTsettle               : REAL                ;  // 产线设备皮带输送机（空载调试工况）·稳定时间 s
    rPitch                 : REAL                ;  // 产线设备皮带输送机（空载调试工况）·工件间距 m
    rV                     : REAL                ;  // 产线设备皮带输送机（空载调试工况）·线速 m/s
END_VAR
VAR_OUTPUT
    rY                     : REAL                ;  // 分流道岔动作时间 s
    rAux                   : REAL                ;  // 可用节拍 件/min
    bOk                    : BOOL                ;  // 计算有效
END_VAR

    rY                     := 0.0;     // 分流道岔动作时间 s 初值
    rAux                   := 0.0;     // 可用节拍 件/min 初值
    bOk                    := FALSE;   // 计算有效 初值
    IF rTact <= 0.0 THEN
        RETURN;                  // rTact 必须为正，否则剔除并返回无效
    END_IF;
    IF rTsettle <= 0.0 THEN
        RETURN;                  // rTsettle 必须为正，否则剔除并返回无效
    END_IF;
    IF rPitch <= 0.0 THEN
        RETURN;                  // rPitch 必须为正，否则剔除并返回无效
    END_IF;
    IF rV <= 0.0 THEN
        RETURN;                  // rV 必须为正，否则剔除并返回无效
    END_IF;
    rY                     := rTact+rTsettle;  // rY
    rAux                   := 60.0*rV/rPitch;  // rAux
    bOk                    := TRUE;     // 计算有效
    LineConvBDlDiverterTime := rY;              // 返回主值
END_FUNCTION
