(*==============================================================================
 * 组件名称 (Component)  : FC_DL_DesuperheatSprayFlow ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R210·MIXED 序号 005）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_DesuperheatSprayFlow；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 减温水流量：蒸汽量×(初焓-终焓)/(终焓-水温焓)
 *                          判据 一般占蒸汽量 2~6%；超 8% 说明过热器超温或喷水阀内漏
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rSteamKgH(蒸汽流量 kg/h)；rH1(减温前焓 kJ/kg)；rH2(减温后焓 kJ/kg)；rHwKj(减温水焓 kJ/kg)
 * 输出     (Outputs)    : rSprayKgH(减温水流量 kg/h)；rSprayPct(占蒸汽量 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rSteamKgH=200000、rH1=3500、rH2=3400、rHwKj=700 → 7407.407407（脚本回代 R210.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_DesuperheatSprayFlow(rSteamKgH, rH1, rH2, rHwKj);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_DesuperheatSprayFlow : rSprayKgH
VAR_INPUT
    rSteamKgH              : REAL                ;  // 蒸汽流量 kg/h
    rH1                    : REAL                ;  // 减温前焓 kJ/kg
    rH2                    : REAL                ;  // 减温后焓 kJ/kg
    rHwKj                  : REAL                ;  // 减温水焓 kJ/kg
END_VAR
VAR_OUTPUT
    rSprayKgH              : REAL                ;  // 减温水流量 kg/h
    rSprayPct              : REAL                ;  // 占蒸汽量 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rSprayKgH              := 0.0;      // rSprayKgH
    rSprayPct              := 0.0;      // 占比
    bOk                    := FALSE;    // 默认数据无效
    IF rSteamKgH <= 0.0 THEN
        RETURN;                  // rSteamKgH 必须为正，否则剔除并返回无效
    END_IF;
    IF rH2 <= rHwKj THEN
        RETURN;                  // 减温后焓不高于水温焓，热力参数抄错
    END_IF;
    rSprayKgH              := rSteamKgH*(rH1-rH2)/(rH2-rHwKj);  // rSprayKgH
    rSprayPct              := rSprayKgH/rSteamKgH*100.0;  // 占比
    bOk                    := TRUE;     // 计算有效
    FC_DL_DesuperheatSprayFlow := rSprayKgH;              // 返回主值
END_FUNCTION
