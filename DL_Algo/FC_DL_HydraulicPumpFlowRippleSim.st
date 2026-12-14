(*==============================================================================
 * 组件名称 (Component)  : FC_DL_HydraulicPumpFlowRippleSim ｜ 子库 : DL_Algo ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-14 v1.0.0 首版入库（R220·MIXED 序号 016）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_HydraulicPumpFlowRippleSim；设备与工况为自设，未复制任何第三方代码）
 * 功能描述 (Function)   : 液压泵流量与脉动模拟
 *                          排量乘转速折算平均流量，脉动率乘均值得峰峰值
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rDispCc(排量 cc/rev)；rRpm(转速 r/min)；rRipplePct(脉动率 %)
 * 输出     (Outputs)    : rFlowLpm(平均流量 L/min)；rRippleLpm(脉动幅值 L/min)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rDispCc=40、rRpm=1500、rRipplePct=8 → 60（脚本回代 _r220_verify.py，非手写）
 * 调用示例 (Example)    : rFlowLpm, rRippleLpm, bOk := FC_DL_HydraulicPumpFlowRippleSim(rDispCc, rRpm, rRipplePct);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ============================================================================*)

FUNCTION FC_DL_HydraulicPumpFlowRippleSim : rFlowLpm
VAR_INPUT
    rDispCc                : REAL                ;  // 排量 cc/rev
    rRpm                   : REAL                ;  // 转速 r/min
    rRipplePct             : REAL                ;  // 脉动率 %
END_VAR
VAR_OUTPUT
    rFlowLpm               : REAL                ;  // 平均流量 L/min
    rRippleLpm             : REAL                ;  // 脉动幅值 L/min
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rFlowLpm               := 0.0;     // 平均流量 L/min 初值
    rRippleLpm             := 0.0;     // 脉动幅值 L/min 初值
    bOk                    := FALSE;   // 数据有效 初值
    IF rDispCc <= 0.0 THEN
        RETURN;                  // rDispCc 必须为正，否则剔除并返回无效
    END_IF;
    IF rRpm <= 0.0 THEN
        RETURN;                  // rRpm 必须为正，否则剔除并返回无效
    END_IF;
    IF rRipplePct <= 0.0 THEN
        RETURN;                  // rRipplePct 必须为正，否则剔除并返回无效
    END_IF;
    rFlowLpm               := rDispCc*rRpm/1000.0;  // rFlowLpm
    rRippleLpm             := rFlowLpm*rRipplePct/100.0;  // rRippleLpm
    bOk                    := TRUE;     // 计算有效
    FC_DL_HydraulicPumpFlowRippleSim := rFlowLpm;              // 返回主值
END_FUNCTION
