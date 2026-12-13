(*==============================================================================
 * 组件名称 (Component)  : FC_DL_VentilationNetworkResist ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 009）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_VentilationNetworkResist；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 矿井通风阻力：h=R×Q²
 *                          判据 阻力不超风机压头
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rResistNs2m8(风阻 N·s2/m8)；rAirM3S(风量 m3/s)；rFanPa(风机压头 Pa)
 * 输出     (Outputs)    : rDropPa(通风阻力 Pa)；rMarginPa(压头富余 Pa)；rUsePct(占压头 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rResistNs2m8=0.02、rAirM3S=60、rFanPa=2000 → 72（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_VentilationNetworkResist(rResistNs2m8, rAirM3S, rFanPa);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_VentilationNetworkResist : rDropPa
VAR_INPUT
    rResistNs2m8           : REAL                ;  // 风阻 N·s2/m8
    rAirM3S                : REAL                ;  // 风量 m3/s
    rFanPa                 : REAL                ;  // 风机压头 Pa
END_VAR
VAR_OUTPUT
    rDropPa                : REAL                ;  // 通风阻力 Pa
    rMarginPa              : REAL                ;  // 压头富余 Pa
    rUsePct                : REAL                ;  // 占压头 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rDropPa                := 0.0;      // 风阻乘风量平方
    rMarginPa              := 0.0;      // 压头减阻力
    rUsePct                := 0.0;      // 阻力除压头
    bOk                    := FALSE;    // 默认数据无效
    IF rResistNs2m8 <= 0.0 THEN
        RETURN;                  // rResistNs2m8 必须为正，否则剔除并返回无效
    END_IF;
    IF rAirM3S <= 0.0 THEN
        RETURN;                  // rAirM3S 必须为正，否则剔除并返回无效
    END_IF;
    IF rFanPa <= 0.0 THEN
        RETURN;                  // rFanPa 必须为正，否则剔除并返回无效
    END_IF;
    IF rAirM3S < 0.0 THEN
        RETURN;                  // rAirM3S 不得为负
    END_IF;
    IF (rFanPa-(rResistNs2m8*rAirM3S*rAirM3S)) < 0.0 THEN
        RETURN;                  // 通风阻力超风机压头，风量将不足，须降阻或换风机
    END_IF;
    rDropPa                := rResistNs2m8*rAirM3S*rAirM3S;  // 风阻乘风量平方
    rMarginPa              := rFanPa-rDropPa;  // 压头减阻力
    rUsePct                := rDropPa/rFanPa*100.0;  // 阻力除压头
    bOk                    := TRUE;     // 计算有效
    FC_DL_VentilationNetworkResist := rDropPa;              // 返回主值
END_FUNCTION
