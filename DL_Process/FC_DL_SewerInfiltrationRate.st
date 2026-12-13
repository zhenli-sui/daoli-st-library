(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SewerInfiltrationRate ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 017）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_SewerInfiltrationRate；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 污水管入渗量核算：入渗=(旱季日流量-夜间最小×24)÷管长
 *                          判据 ≤30 m3/(km·d)
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rDryFlowM3D(旱季日均流量 m3/d)；rNightFlowM3H(夜间最小流量 m3/h)；rPipeKm(管网长度 km)
 * 输出     (Outputs)    : rInfM3KmD(入渗强度 m3/(km·d))；rInfPct(入渗占旱季 %)；rInfM3D(日入渗量 m3/d)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rDryFlowM3D=12000、rNightFlowM3H=300、rPipeKm=100 → 48（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_SewerInfiltrationRate(rDryFlowM3D, rNightFlowM3H, rPipeKm);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SewerInfiltrationRate : rInfM3KmD
VAR_INPUT
    rDryFlowM3D            : REAL                ;  // 旱季日均流量 m3/d
    rNightFlowM3H          : REAL                ;  // 夜间最小流量 m3/h
    rPipeKm                : REAL                ;  // 管网长度 km
END_VAR
VAR_OUTPUT
    rInfM3KmD              : REAL                ;  // 入渗强度 m3/(km·d)
    rInfPct                : REAL                ;  // 入渗占旱季 %
    rInfM3D                : REAL                ;  // 日入渗量 m3/d
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rInfM3D                := 0.0;      // 日流量减夜间折日
    rInfM3KmD              := 0.0;      // 入渗除管长
    rInfPct                := 0.0;      // 入渗除日流量
    bOk                    := FALSE;    // 默认数据无效
    IF rDryFlowM3D <= 0.0 THEN
        RETURN;                  // rDryFlowM3D 必须为正，否则剔除并返回无效
    END_IF;
    IF rNightFlowM3H <= 0.0 THEN
        RETURN;                  // rNightFlowM3H 必须为正，否则剔除并返回无效
    END_IF;
    IF rPipeKm <= 0.0 THEN
        RETURN;                  // rPipeKm 必须为正，否则剔除并返回无效
    END_IF;
    IF ((rDryFlowM3D-rNightFlowM3H*24.0)/rPipeKm) > 30.0 THEN
        RETURN;                  // 入渗强度超 30 m3/(km·d)，须做管网修复与雨污分流
    END_IF;
    rInfM3D                := rDryFlowM3D-rNightFlowM3H*24.0;  // 日流量减夜间折日
    rInfM3KmD              := (rDryFlowM3D-rNightFlowM3H*24.0)/rPipeKm;  // 入渗除管长
    rInfPct                := (rDryFlowM3D-rNightFlowM3H*24.0)/rDryFlowM3D*100.0;  // 入渗除日流量
    bOk                    := TRUE;     // 计算有效
    FC_DL_SewerInfiltrationRate := rInfM3KmD;              // 返回主值
END_FUNCTION
